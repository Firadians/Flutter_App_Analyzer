package com.example.flutter_analyzer

import android.app.Service
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.VpnService
import android.os.Build
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.util.Log
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean

class FlutterShieldVpnService : VpnService() {
    private val isRunning = AtomicBoolean(false)
    private var vpnInterface: ParcelFileDescriptor? = null
    private var networkCallback: ((Map<String, Any>) -> Unit)? = null
    private val connections = ConcurrentHashMap<String, Socket>()
    private var defaultNetwork: Network? = null

    companion object {
        private const val TAG = "FlutterShieldVpn"
        private const val VPN_ADDRESS = "10.0.0.2"
        private const val VPN_ROUTE = "0.0.0.0"
        private const val VPN_MTU = 1500
        private var instance: FlutterShieldVpnService? = null

        fun setNetworkCallback(callback: (Map<String, Any>) -> Unit) {
            instance?.networkCallback = callback
        }

        fun clearNetworkCallback() {
            instance?.networkCallback = null
        }
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val connectivityManager = getSystemService(ConnectivityManager::class.java)
            defaultNetwork = connectivityManager?.activeNetwork
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val packageName = intent?.getStringExtra("packageName")
        startVpn(packageName)
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }

    override fun onDestroy() {
        super.onDestroy()
        stopVpn()
        instance = null
    }

    fun startVpn(packageName: String?): Boolean {
        if (isRunning.get()) {
            return true
        }

        try {
            val builder = Builder()
            builder.setSession("FlutterShield VPN")
            builder.addAddress(VPN_ADDRESS, 30)
            builder.addRoute(VPN_ROUTE, 0)
            builder.addDnsServer("8.8.8.8")
            builder.addDnsServer("8.8.4.4")
            builder.setMtu(VPN_MTU)
            builder.setBlocking(false)

            vpnInterface = builder.establish()
            if (vpnInterface == null) {
                Log.e(TAG, "Failed to establish VPN interface")
                return false
            }

            isRunning.set(true)
            startPacketCapture(packageName)
            return true
        } catch (e: Exception) {
            Log.e(TAG, "Error starting VPN: ${e.message}", e)
            return false
        }
    }

    fun stopVpn() {
        if (!isRunning.get()) {
            return
        }

        isRunning.set(false)
        
        connections.values.forEach { socket ->
            try {
                socket.close()
            } catch (e: Exception) {
            }
        }
        connections.clear()
        
        vpnInterface?.close()
        vpnInterface = null
    }

    private fun startPacketCapture(packageName: String?) {
        Thread {
            val vpnInput = FileInputStream(vpnInterface!!.fileDescriptor)
            val vpnOutput = FileOutputStream(vpnInterface!!.fileDescriptor)
            val buffer = ByteArray(VPN_MTU)

            while (isRunning.get()) {
                try {
                    val length = vpnInput.read(buffer)
                    if (length > 0) {
                        val packetCopy = ByteArray(length)
                        System.arraycopy(buffer, 0, packetCopy, 0, length)
                        
                        Thread {
                            val packetInfo = parsePacketInfo(packetCopy, length, packageName)
                            if (packetInfo != null) {
                                networkCallback?.invoke(packetInfo)
                            }
                        }.start()
                        
                        forwardPacket(buffer, length, vpnOutput)
                    }
                } catch (e: Exception) {
                    if (isRunning.get()) {
                        Log.e(TAG, "Error reading packet: ${e.message}")
                    }
                }
            }
        }.start()
    }

    private fun forwardPacket(buffer: ByteArray, length: Int, vpnOutput: FileOutputStream) {
        try {
            if (length < 20) {
                vpnOutput.write(buffer, 0, length)
                vpnOutput.flush()
                return
            }

            val byteBuffer = ByteBuffer.wrap(buffer, 0, length).order(ByteOrder.BIG_ENDIAN)
            val versionAndIHL = byteBuffer.get(0).toInt() and 0xFF
            val version = versionAndIHL shr 4
            
            if (version != 4) {
                vpnOutput.write(buffer, 0, length)
                vpnOutput.flush()
                return
            }

            val protocol = byteBuffer.get(9).toInt() and 0xFF
            if (protocol == 6) {
                val dstIp = getIpAddress(byteBuffer, 16)
                val dstPort = ((byteBuffer.get(22).toInt() and 0xFF) shl 8) or
                        (byteBuffer.get(23).toInt() and 0xFF)
                
                val srcIp = getIpAddress(byteBuffer, 12)
                val srcPort = ((byteBuffer.get(20).toInt() and 0xFF) shl 8) or
                        (byteBuffer.get(21).toInt() and 0xFF)
                
                val connectionKey = "$srcIp:$srcPort->$dstIp:$dstPort"
                
                try {
                    val socket = connections.getOrPut(connectionKey) {
                        createProtectedSocket(dstIp, dstPort, connectionKey, vpnOutput)
                    }

                    if (socket != null && socket.isConnected && !socket.isClosed) {
                        try {
                            val ihl = (versionAndIHL and 0x0F) * 4
                            val tcpHeaderLength = ((byteBuffer.get(ihl + 12).toInt() and 0xF0) shr 4) * 4
                            val totalHeaderLength = ihl + tcpHeaderLength
                            
                            if (length > totalHeaderLength) {
                                val payload = ByteArray(length - totalHeaderLength)
                                byteBuffer.position(totalHeaderLength)
                                byteBuffer.get(payload)
                                
                                if (payload.isNotEmpty()) {
                                    socket.outputStream.write(payload)
                                    socket.outputStream.flush()
                                }
                            }
                        } catch (e: Exception) {
                            Log.e(TAG, "Error writing to socket: ${e.message}")
                            connections.remove(connectionKey)
                            try {
                                socket.close()
                            } catch (e2: Exception) {
                            }
                            vpnOutput.write(buffer, 0, length)
                            vpnOutput.flush()
                        }
                    } else {
                        connections.remove(connectionKey)
                        vpnOutput.write(buffer, 0, length)
                        vpnOutput.flush()
                    }
                } catch (e: Exception) {
                    connections.remove(connectionKey)
                    Log.e(TAG, "Error forwarding to socket: ${e.message}")
                    vpnOutput.write(buffer, 0, length)
                    vpnOutput.flush()
                }
            } else {
                vpnOutput.write(buffer, 0, length)
                vpnOutput.flush()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error in forwardPacket: ${e.message}")
            try {
                vpnOutput.write(buffer, 0, length)
                vpnOutput.flush()
            } catch (e2: Exception) {
            }
        }
    }

    private fun createProtectedSocket(
        dstIp: String,
        dstPort: Int,
        connectionKey: String,
        vpnOutput: FileOutputStream
    ): Socket? {
        return try {
            val sock = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && defaultNetwork != null) {
                try {
                    val networkSock = defaultNetwork!!.socketFactory.createSocket()
                    protect(networkSock)
                    networkSock.connect(InetSocketAddress(dstIp, dstPort), 10000)
                    networkSock.tcpNoDelay = true
                    networkSock.soTimeout = 30000
                    networkSock.keepAlive = true
                    Log.d(TAG, "Created network socket for $connectionKey")
                    networkSock
                } catch (e: Exception) {
                    Log.w(TAG, "Failed to use network socket factory: ${e.message}, trying regular socket")
                    val regularSock = Socket()
                    protect(regularSock)
                    regularSock.connect(InetSocketAddress(dstIp, dstPort), 10000)
                    regularSock.tcpNoDelay = true
                    regularSock.soTimeout = 30000
                    regularSock.keepAlive = true
                    regularSock
                }
            } else {
                val regularSock = Socket()
                protect(regularSock)
                regularSock.connect(InetSocketAddress(dstIp, dstPort), 10000)
                regularSock.tcpNoDelay = true
                regularSock.soTimeout = 30000
                regularSock.keepAlive = true
                regularSock
            }
            
            Thread {
                try {
                    val responseBuffer = ByteArray(8192)
                    while (isRunning.get() && sock.isConnected && !sock.isClosed) {
                        try {
                            val bytesRead = sock.inputStream.read(responseBuffer)
                            if (bytesRead > 0) {
                                vpnOutput.write(responseBuffer, 0, bytesRead)
                                vpnOutput.flush()
                            } else if (bytesRead == -1) {
                                break
                            }
                        } catch (e: java.net.SocketTimeoutException) {
                            continue
                        } catch (e: Exception) {
                            if (isRunning.get()) {
                                Log.d(TAG, "Read error: ${e.message}")
                            }
                            break
                        }
                    }
                } catch (e: Exception) {
                    if (isRunning.get()) {
                        Log.d(TAG, "Response thread ended: ${e.message}")
                    }
                } finally {
                    connections.remove(connectionKey)
                    try {
                        sock.close()
                    } catch (e: Exception) {
                    }
                }
            }.start()
            
            sock
        } catch (e: Exception) {
            Log.e(TAG, "Failed to create socket for $connectionKey: ${e.message}")
            null
        }
    }

    private fun parsePacketInfo(
        buffer: ByteArray,
        length: Int,
        filterPackageName: String?
    ): Map<String, Any>? {
        if (length < 20) return null

        try {
            val byteBuffer = ByteBuffer.wrap(buffer, 0, length).order(ByteOrder.BIG_ENDIAN)

            val versionAndIHL = byteBuffer.get(0).toInt() and 0xFF
            val version = versionAndIHL shr 4
            if (version != 4) return null

            val protocol = byteBuffer.get(9).toInt() and 0xFF
            if (protocol != 6) return null

            val srcIp = getIpAddress(byteBuffer, 12)
            val dstIp = getIpAddress(byteBuffer, 16)
            val srcPort = ((byteBuffer.get(20).toInt() and 0xFF) shl 8) or
                    (byteBuffer.get(21).toInt() and 0xFF)
            val dstPort = ((byteBuffer.get(22).toInt() and 0xFF) shl 8) or
                    (byteBuffer.get(23).toInt() and 0xFF)

            val ihl = (versionAndIHL and 0x0F) * 4
            val tcpHeaderLength = ((byteBuffer.get(ihl + 12).toInt() and 0xF0) shr 4) * 4
            val totalHeaderLength = ihl + tcpHeaderLength

            if (length <= totalHeaderLength) return null

            val payloadLength = length - totalHeaderLength
            if (payloadLength > 0) {
                val payload = ByteArray(payloadLength)
                byteBuffer.position(totalHeaderLength)
                byteBuffer.get(payload)

                val appInfo = getAppInfoForConnection(srcIp, srcPort, dstIp, dstPort)
                if (filterPackageName != null && appInfo["packageName"] != filterPackageName) {
                    return null
                }

                val url = extractUrl(payload, dstPort)
                val method = extractMethod(payload)

                if (url != null && method != null) {
                    return mapOf(
                        "id" to "${System.currentTimeMillis()}_${srcPort}",
                        "method" to method,
                        "url" to url,
                        "timestamp" to System.currentTimeMillis(),
                        "packageName" to (appInfo["packageName"] as? String ?: "unknown"),
                        "appName" to (appInfo["appName"] as? String ?: "Unknown"),
                        "srcIp" to srcIp,
                        "dstIp" to dstIp,
                        "srcPort" to srcPort,
                        "dstPort" to dstPort
                    )
                }
            }

            return null
        } catch (e: Exception) {
            return null
        }
    }

    private fun getIpAddress(byteBuffer: ByteBuffer, offset: Int): String {
        return "${byteBuffer.get(offset).toInt() and 0xFF}." +
                "${byteBuffer.get(offset + 1).toInt() and 0xFF}." +
                "${byteBuffer.get(offset + 2).toInt() and 0xFF}." +
                "${byteBuffer.get(offset + 3).toInt() and 0xFF}"
    }

    private fun getAppInfoForConnection(
        srcIp: String,
        srcPort: Int,
        dstIp: String,
        dstPort: Int
    ): Map<String, String> {
        return try {
            val packageManager = applicationContext.packageManager
            val uid = getUidForConnection(srcIp, srcPort)
            if (uid > 0) {
                val packageName = packageManager.getPackagesForUid(uid)?.firstOrNull() ?: "unknown"
                val appInfo = packageManager.getApplicationInfo(packageName, 0)
                val appName = packageManager.getApplicationLabel(appInfo).toString()
                mapOf("packageName" to packageName, "appName" to appName)
            } else {
                mapOf("packageName" to "unknown", "appName" to "Unknown")
            }
        } catch (e: Exception) {
            mapOf("packageName" to "unknown", "appName" to "Unknown")
        }
    }

    private fun getUidForConnection(srcIp: String, srcPort: Int): Int {
        return try {
            val file = java.io.File("/proc/net/tcp")
            if (!file.exists()) return -1

            file.readLines().forEach { line ->
                if (line.contains(":${srcPort.toString(16)}")) {
                    val parts = line.trim().split("\\s+".toRegex())
                    if (parts.size > 7) {
                        val uid = parts[7].toIntOrNull() ?: return@forEach
                        return uid
                    }
                }
            }
            -1
        } catch (e: Exception) {
            -1
        }
    }

    private fun extractMethod(payload: ByteArray): String? {
        val payloadString = String(payload, Charsets.UTF_8)
        val methods = listOf("GET", "POST", "PUT", "DELETE", "PATCH", "HEAD", "OPTIONS")
        for (method in methods) {
            if (payloadString.startsWith(method)) {
                return method
            }
        }
        return null
    }

    private fun extractUrl(payload: ByteArray, dstPort: Int): String? {
        val payloadString = String(payload, Charsets.UTF_8)
        val method = extractMethod(payload) ?: return null

        val lines = payloadString.split("\r\n", "\n")
        if (lines.isEmpty()) return null

        val requestLine = lines[0]
        val parts = requestLine.split(" ")
        if (parts.size < 2) return null

        val path = parts[1]
        val hostHeader = lines.find { it.startsWith("Host:", ignoreCase = true) }
        val host = hostHeader?.substringAfter(":")?.trim() ?: return null

        val protocol = if (dstPort == 443) "https" else "http"
        return "$protocol://$host$path"
    }
}
