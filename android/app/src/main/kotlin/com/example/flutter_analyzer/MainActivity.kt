package com.example.flutter_analyzer

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.Context.RECEIVER_EXPORTED
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.VpnService
import android.os.Build
import android.os.Debug
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.util.Log
import java.io.BufferedReader
import java.io.InputStreamReader
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors
import java.util.zip.ZipFile

class MainActivity: FlutterActivity() {
    private val CHANNEL_SCANNER = "flutter_analyzer/apk_scanner"
    private val CHANNEL_PARSER = "flutter_analyzer/apk_parser"
    private val CHANNEL_NETWORK = "flutter_shield/network"
    private val EVENT_CHANNEL_NETWORK = "flutter_shield/network_stream"
    private val CHANNEL_PERFORMANCE = "flutter_shield/performance"
    private val EVENT_CHANNEL_PERFORMANCE = "flutter_shield/performance_stream"
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var isNetworkMonitoring = false
    private var networkEventSink: EventChannel.EventSink? = null
    private var isPerformanceMonitoring = false
    private var performanceEventSink: EventChannel.EventSink? = null
    private var monitoredPackageName: String? = null
    private val performanceHandler = Handler(Looper.getMainLooper())
    private var performanceRunnable: Runnable? = null
    private var networkRequestReceiver: NetworkRequestReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_SCANNER).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstalledApps" -> {
                    executor.execute {
                        try {
                            val apps = getInstalledApps()
                            mainHandler.post {
                                result.success(apps)
                            }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("ERROR", "Failed to get installed apps: ${e.message}", null)
                            }
                        }
                    }
                }
                "analyzeApkFile" -> {
                    val filePath = call.argument<String>("filePath")
                    if (filePath == null) {
                        result.error("ERROR", "File path is null", null)
                        return@setMethodCallHandler
                    }
                    executor.execute {
                        try {
                            val appInfo = analyzeApkFile(filePath)
                            mainHandler.post {
                                result.success(appInfo)
                            }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("ERROR", "Failed to analyze APK: ${e.message}", null)
                            }
                        }
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NETWORK).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestVpnPermission" -> {
                    val intent = VpnService.prepare(applicationContext)
                    if (intent != null) {
                        mainHandler.post {
                            startActivityForResult(intent, 1)
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }
                "startMonitoring" -> {
                    val packageName = call.argument<String>("packageName")
                    Log.d("MainActivity", "startMonitoring called with packageName: $packageName")
                    monitoredPackageName = packageName
                    
                    mainHandler.post {
                        try {
                            // Always register the receiver to ensure it's listening
                            // The manifest receiver will also catch broadcasts, but we use dynamic registration
                            // to have access to the eventSink
                            if (networkRequestReceiver == null) {
                                Log.d("MainActivity", "Creating new NetworkRequestReceiver for package: $packageName")
                                networkRequestReceiver = NetworkRequestReceiver(networkEventSink, packageName)
                            } else {
                                Log.d("MainActivity", "Updating existing NetworkRequestReceiver to monitor: $packageName")
                                networkRequestReceiver?.updateEventSink(networkEventSink)
                                networkRequestReceiver?.updateMonitoredPackage(packageName)
                            }
                            
                            // Register the receiver with the intent filter
                            val filter = IntentFilter(NetworkRequestReceiver.ACTION_NETWORK_REQUEST)
                            filter.priority = 1000 // High priority to receive broadcasts
                            try {
                                unregisterReceiver(networkRequestReceiver) // Unregister first if already registered
                            } catch (e: Exception) {
                                // Ignore if not registered
                            }
                            // RECEIVER_EXPORTED is required for Android 13+ to receive broadcasts from other apps
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                registerReceiver(networkRequestReceiver, filter, RECEIVER_EXPORTED)
                            } else {
                                @Suppress("DEPRECATION")
                                registerReceiver(networkRequestReceiver, filter)
                            }
                            Log.d("MainActivity", "✅ BroadcastReceiver registered for action: ${NetworkRequestReceiver.ACTION_NETWORK_REQUEST}")
                            
                            isNetworkMonitoring = true
                            Log.d("MainActivity", "✅ Network monitoring started for package: $packageName")
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e("MainActivity", "❌ Error starting monitoring: ${e.message}", e)
                            result.error("MONITOR_ERROR", "Error: ${e.message}", null)
                        }
                    }
                }
                "stopMonitoring" -> {
                    Log.d("MainActivity", "stopMonitoring called")
                    mainHandler.post {
                        try {
                            networkRequestReceiver?.let {
                                unregisterReceiver(it)
                                Log.d("MainActivity", "✅ BroadcastReceiver unregistered")
                            }
                            networkRequestReceiver = null
                            monitoredPackageName = null
                            isNetworkMonitoring = false
                            Log.d("MainActivity", "✅ Network monitoring stopped")
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e("MainActivity", "❌ Error stopping monitoring: ${e.message}", e)
                            result.error("MONITOR_ERROR", "Error: ${e.message}", null)
                        }
                    }
                }
                "getWidgetApiCorrelations" -> {
                    result.success(emptyList<Map<String, Any>>())
                }
                "getNetworkHistory" -> {
                    result.success(emptyList<Map<String, Any>>())
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

                    EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL_NETWORK).setStreamHandler(
                        object : EventChannel.StreamHandler {
                            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                                Log.d("MainActivity", "✅ EventChannel onListen called - networkEventSink set")
                                networkEventSink = events
                                networkRequestReceiver?.updateEventSink(events)
                                
                                // Pre-register receiver when event channel is set up
                                // This ensures we're ready to receive broadcasts even before monitoring starts
                                if (networkRequestReceiver == null) {
                                    Log.d("MainActivity", "Pre-registering NetworkRequestReceiver for early broadcast reception")
                                    networkRequestReceiver = NetworkRequestReceiver(events, null)
                                    val filter = IntentFilter(NetworkRequestReceiver.ACTION_NETWORK_REQUEST)
                                    filter.priority = 1000
                                    try {
                                        // RECEIVER_EXPORTED is required for Android 13+ to receive broadcasts from other apps
                                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                            registerReceiver(networkRequestReceiver, filter, RECEIVER_EXPORTED)
                                        } else {
                                            @Suppress("DEPRECATION")
                                            registerReceiver(networkRequestReceiver, filter)
                                        }
                                        Log.d("MainActivity", "✅ NetworkRequestReceiver pre-registered")
                                    } catch (e: Exception) {
                                        Log.e("MainActivity", "Failed to pre-register receiver: ${e.message}")
                                    }
                                }
                            }

                            override fun onCancel(arguments: Any?) {
                                Log.d("MainActivity", "⚠️ EventChannel onCancel called - networkEventSink cleared")
                                networkEventSink = null
                                networkRequestReceiver?.updateEventSink(null)
                            }
                        }
                    )

                    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_PERFORMANCE).setMethodCallHandler { call, result ->
                        when (call.method) {
                            "getAppPerformance" -> {
                                val packageName = call.argument<String>("packageName")
                                executor.execute {
                                    try {
                                        val metrics = getAppPerformanceMetrics(packageName)
                                        mainHandler.post {
                                            result.success(metrics)
                                        }
                                    } catch (e: Exception) {
                                        mainHandler.post {
                                            result.error("PERFORMANCE_ERROR", "Error getting performance: ${e.message}", null)
                                        }
                                    }
                                }
                            }
                            "startPerformanceMonitoring" -> {
                                val packageName = call.argument<String>("packageName")
                                executor.execute {
                                    try {
                                        startPerformanceMonitoring(packageName)
                                        mainHandler.post {
                                            result.success(true)
                                        }
                                    } catch (e: Exception) {
                                        mainHandler.post {
                                            result.error("PERFORMANCE_ERROR", "Error starting monitoring: ${e.message}", null)
                                        }
                                    }
                                }
                            }
                            "stopPerformanceMonitoring" -> {
                                executor.execute {
                                    try {
                                        stopPerformanceMonitoring()
                                        mainHandler.post {
                                            result.success(true)
                                        }
                                    } catch (e: Exception) {
                                        mainHandler.post {
                                            result.error("PERFORMANCE_ERROR", "Error stopping monitoring: ${e.message}", null)
                                        }
                                    }
                                }
                            }
                            else -> {
                                result.notImplemented()
                            }
                        }
                    }

                    EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL_PERFORMANCE).setStreamHandler(
                        object : EventChannel.StreamHandler {
                            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                                performanceEventSink = events
                            }

                            override fun onCancel(arguments: Any?) {
                                performanceEventSink = null
                            }
                        }
                    )
    }

    private fun getInstalledApps(): List<Map<String, Any?>> {
        val apps = mutableListOf<Map<String, Any?>>()
        val packageManager = applicationContext.packageManager
        
        val flags = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                PackageManager.GET_META_DATA or PackageManager.MATCH_ALL
            } else {
                @Suppress("DEPRECATION")
                PackageManager.GET_META_DATA or PackageManager.MATCH_UNINSTALLED_PACKAGES
            }
        } catch (e: Exception) {
            PackageManager.GET_META_DATA
        }

        val installedPackages = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getInstalledPackages(flags)
            } else {
                @Suppress("DEPRECATION")
                packageManager.getInstalledPackages(flags)
            }
        } catch (e: SecurityException) {
            return emptyList()
        } catch (e: Exception) {
            return emptyList()
        }
        
        installedPackages.forEach { packageInfo: android.content.pm.PackageInfo ->
            try {
                val appInfo = packageInfo.applicationInfo ?: return@forEach
                val appName = packageManager.getApplicationLabel(appInfo).toString()
                val packageName = packageInfo.packageName
                val versionName = packageInfo.versionName ?: "Unknown"
                val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    packageInfo.longVersionCode.toString()
                } else {
                    @Suppress("DEPRECATION")
                    packageInfo.versionCode.toString()
                }
                
                @Suppress("DEPRECATION")
                val sourceDir = appInfo.sourceDir ?: appInfo.publicSourceDir ?: return@forEach
                val file = File(sourceDir)
                val fileSize = if (file.exists()) file.length().toInt() else null
                
                val isFlutterApp = isFlutterApp(packageInfo, packageManager)
                
                val iconBytes = try {
                    val drawable = packageManager.getApplicationIcon(appInfo)
                    drawableToByteArray(drawable)
                } catch (e: Exception) {
                    null
                }
                
                val appMap = mapOf(
                    "packageName" to packageName,
                    "appName" to appName,
                    "version" to versionName,
                    "versionCode" to versionCode,
                    "filePath" to sourceDir,
                    "fileSize" to fileSize,
                    "isFlutterApp" to isFlutterApp,
                    "iconBytes" to iconBytes
                )
                
                apps.add(appMap)
            } catch (e: Exception) {
            }
        }
        
        return apps
    }

    private fun isFlutterApp(packageInfo: android.content.pm.PackageInfo, packageManager: PackageManager): Boolean {
        return try {
            val appInfo = packageInfo.applicationInfo ?: return false
            @Suppress("DEPRECATION")
            val sourceDir = appInfo.sourceDir ?: return false
            
            val apkFile = ZipFile(sourceDir)
            val entries = apkFile.entries()
            
            var hasFlutterAssets = false
            var hasFlutterLib = false
            var checkedCount = 0
            val maxChecks = 100
            
            while (entries.hasMoreElements() && checkedCount < maxChecks) {
                val entry = entries.nextElement()
                val name = entry.name
                checkedCount++
                
                if (!hasFlutterAssets && name.startsWith("assets/flutter_assets/")) {
                    hasFlutterAssets = true
                }
                if (!hasFlutterLib && name.startsWith("lib/") && (name.contains("libflutter.so") || name.contains("libapp.so"))) {
                    hasFlutterLib = true
                }
                
                if (hasFlutterAssets && hasFlutterLib) {
                    apkFile.close()
                    return true
                }
            }
            
            apkFile.close()
            hasFlutterAssets || hasFlutterLib
        } catch (e: Exception) {
            false
        }
    }

    private fun analyzeApkFile(filePath: String): Map<String, Any?> {
        val file = File(filePath)
        if (!file.exists()) {
            throw Exception("APK file not found")
        }
        
        val packageManager = applicationContext.packageManager
        val packageInfo = packageManager.getPackageArchiveInfo(filePath, 0)
        
        if (packageInfo == null) {
            throw Exception("Failed to parse APK")
        }
        
        val appInfo = packageInfo.applicationInfo ?: throw Exception("ApplicationInfo is null")
        
        val appName = packageManager.getApplicationLabel(appInfo).toString()
        val packageName = packageInfo.packageName
        val versionName = packageInfo.versionName ?: "Unknown"
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packageInfo.longVersionCode.toString()
        } else {
            @Suppress("DEPRECATION")
            packageInfo.versionCode.toString()
        }
        
        val isFlutterApp = isFlutterApp(packageInfo, packageManager)
        
        val iconBytes = try {
            val drawable = packageManager.getApplicationIcon(appInfo)
            drawableToByteArray(drawable)
        } catch (e: Exception) {
            null
        }
        
        return mapOf(
            "packageName" to packageName,
            "appName" to appName,
            "version" to versionName,
            "versionCode" to versionCode,
            "filePath" to filePath,
            "fileSize" to file.length().toInt(),
            "isFlutterApp" to isFlutterApp,
            "iconBytes" to iconBytes
        )
    }
    
    private fun drawableToByteArray(drawable: Drawable): ByteArray? {
        return try {
            val bitmap = when (drawable) {
                is BitmapDrawable -> drawable.bitmap
                else -> {
                    val bitmap = Bitmap.createBitmap(
                        drawable.intrinsicWidth.coerceAtLeast(1),
                        drawable.intrinsicHeight.coerceAtLeast(1),
                        Bitmap.Config.ARGB_8888
                    )
                    val canvas = Canvas(bitmap)
                    drawable.setBounds(0, 0, canvas.width, canvas.height)
                    drawable.draw(canvas)
                    bitmap
                }
            }
            
            val outputStream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, outputStream)
            outputStream.toByteArray()
        } catch (e: Exception) {
            null
        }
    }

    private fun getAppPerformanceMetrics(packageName: String?): Map<String, Any> {
        val metrics = mutableMapOf<String, Any>()
        
        if (packageName == null) {
            return metrics
        }

        try {
            val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val packageManager = applicationContext.packageManager
            
            val uid = try {
                packageManager.getApplicationInfo(packageName, 0).uid
            } catch (e: Exception) {
                return metrics
            }
            
            val memInfo = ActivityManager.MemoryInfo()
            activityManager.getMemoryInfo(memInfo)
            val totalMemory = memInfo.totalMem
            
            val pid = getPidForPackage(packageName)
            if (pid > 0) {
                val pids = intArrayOf(pid)
                val memoryInfo = activityManager.getProcessMemoryInfo(pids)
                if (memoryInfo.isNotEmpty()) {
                    val processMemory = memoryInfo[0]
                    val usedMemory = processMemory.totalPss * 1024L
                    metrics["memoryUsed"] = usedMemory
                    metrics["memoryUsedMB"] = (usedMemory / 1024.0 / 1024.0)
                    metrics["memoryPercent"] = ((usedMemory.toDouble() / totalMemory) * 100)
                }
            }

            val cpuUsage = getCpuUsageForPackage(packageName)
            metrics["cpuUsage"] = cpuUsage

            val frameRate = getFrameRateForPackage(packageName)
            if (frameRate > 0) {
                metrics["frameRate"] = frameRate
            }

            metrics["timestamp"] = System.currentTimeMillis()
            metrics["packageName"] = packageName
            metrics["appName"] = try {
                val appInfo = packageManager.getApplicationInfo(packageName, 0)
                packageManager.getApplicationLabel(appInfo).toString()
            } catch (e: Exception) {
                "Unknown"
            }
        } catch (e: Exception) {
            metrics["error"] = e.message ?: "Unknown error"
        }

        return metrics
    }

    private fun getPidForPackage(packageName: String): Int {
        return try {
            val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val runningApps = activityManager.runningAppProcesses
            runningApps?.find { it.processName == packageName }?.pid ?: -1
        } catch (e: Exception) {
            -1
        }
    }

    private fun getCpuUsageForPackage(packageName: String): Double {
        return try {
            val pid = getPidForPackage(packageName)
            if (pid <= 0) return 0.0

            try {
                val statFile = java.io.File("/proc/$pid/stat")
                if (!statFile.exists()) return 0.0
                
                val statContent = statFile.readText()
                val statParts = statContent.split(" ")
                if (statParts.size >= 14) {
                    val utime = statParts[13].toLongOrNull() ?: 0L
                    val stime = statParts[14].toLongOrNull() ?: 0L
                    val totalTime = utime + stime
                    
                    val uptimeFile = java.io.File("/proc/uptime")
                    val uptimeContent = uptimeFile.readText()
                    val uptime = uptimeContent.split(" ")[0].toDoubleOrNull() ?: 0.0
                    
                    val cpuPercent = if (uptime > 0) {
                        (totalTime / uptime) * 100.0
                    } else {
                        0.0
                    }
                    return cpuPercent.coerceIn(0.0, 100.0)
                }
                0.0
            } catch (e: Exception) {
                0.0
            }
        } catch (e: Exception) {
            0.0
        }
    }

    private fun getFrameRateForPackage(packageName: String): Int {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val pid = getPidForPackage(packageName)
                if (pid <= 0) return 0
                
                try {
                    val process = Runtime.getRuntime().exec("dumpsys gfxinfo $pid")
                    val reader = BufferedReader(InputStreamReader(process.inputStream))
                    var line: String?
                    var totalFrameTime = 0.0
                    var frameCountInWindow = 0

                    while (reader.readLine().also { line = it } != null) {
                        if (line?.matches(Regex(".*\\d+.*\\d+.*\\d+.*")) == true && line?.contains("ms") == true) {
                            val times = Regex("(\\d+\\.?\\d*)").findAll(line ?: "")
                            var frameTime = 0.0
                            times.forEach { match ->
                                frameTime += match.value.toDoubleOrNull() ?: 0.0
                            }
                            if (frameTime > 0) {
                                totalFrameTime += frameTime
                                frameCountInWindow++
                            }
                        }
                    }
                    reader.close()
                    process.destroy()

                    if (frameCountInWindow > 0) {
                        val avgFrameTime = totalFrameTime / frameCountInWindow
                        val fps = if (avgFrameTime > 0) (1000.0 / avgFrameTime).toInt() else 0
                        return fps.coerceIn(0, 120)
                    }
                } catch (e: Exception) {
                    // Fallback: return 0 if dumpsys fails
                }
            }
            0
        } catch (e: Exception) {
            0
        }
    }

    private fun startPerformanceMonitoring(packageName: String?) {
        if (isPerformanceMonitoring) {
            stopPerformanceMonitoring()
        }
        
        monitoredPackageName = packageName
        isPerformanceMonitoring = true

        performanceRunnable = object : Runnable {
            override fun run() {
                if (isPerformanceMonitoring && monitoredPackageName != null) {
                    val metrics = getAppPerformanceMetrics(monitoredPackageName)
                    performanceEventSink?.success(metrics)
                    performanceHandler.postDelayed(this, 1000)
                }
            }
        }
        performanceHandler.post(performanceRunnable!!)
    }

    private fun stopPerformanceMonitoring() {
        isPerformanceMonitoring = false
        monitoredPackageName = null
        performanceRunnable?.let { performanceHandler.removeCallbacks(it) }
        performanceRunnable = null
    }
}
