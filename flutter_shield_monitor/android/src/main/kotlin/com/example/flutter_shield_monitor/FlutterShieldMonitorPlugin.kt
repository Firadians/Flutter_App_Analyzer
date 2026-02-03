package com.example.flutter_shield_monitor

import android.content.Intent
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class FlutterShieldMonitorPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: android.content.Context
    private val TAG = "FlutterShieldMonitor"

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "flutter_shield_monitor")
        channel.setMethodCallHandler(this)
        context = binding.applicationContext
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initialize" -> {
                result.success(null)
            }
            "sendNetworkRequest" -> {
                val method = call.argument<String>("method") ?: ""
                val url = call.argument<String>("url") ?: ""
                val headers = call.argument<Map<String, String>>("headers")
                val body = call.argument<String>("body")
                val statusCode = call.argument<Int>("statusCode")
                val responseBody = call.argument<String>("responseBody")
                val responseHeaders = call.argument<Map<String, String>>("responseHeaders")
                val duration = call.argument<Int>("duration") ?: 0
                val timestamp = call.argument<Long>("timestamp") ?: System.currentTimeMillis()

                Log.d(TAG, "Received network request: $method $url from package: ${context.packageName}")
                sendToFlutterShield(
                    method = method,
                    url = url,
                    headers = headers,
                    body = body,
                    statusCode = statusCode,
                    responseBody = responseBody,
                    responseHeaders = responseHeaders,
                    duration = duration,
                    timestamp = timestamp
                )
                result.success(null)
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun sendToFlutterShield(
        method: String,
        url: String,
        headers: Map<String, String>?,
        body: String?,
        statusCode: Int?,
        responseBody: String?,
        responseHeaders: Map<String, String>?,
        duration: Int,
        timestamp: Long
    ) {
        try {
            val senderPackage = context.packageName
            Log.d(TAG, "Sending broadcast for $method $url from package: $senderPackage")
            
            val intent = Intent("com.example.flutter_analyzer.NETWORK_REQUEST")
            // Include the sender's package name so FlutterShield can filter correctly
            intent.putExtra("packageName", senderPackage)
            intent.putExtra("method", method)
            intent.putExtra("url", url)
            intent.putExtra("duration", duration)
            intent.putExtra("timestamp", timestamp)
            
            if (headers != null) {
                val headersBundle = android.os.Bundle()
                headers.forEach { (key, value) ->
                    headersBundle.putString(key, value)
                }
                intent.putExtra("headers", headersBundle)
            }
            
            if (body != null) {
                intent.putExtra("body", body)
            }
            
            if (statusCode != null) {
                intent.putExtra("statusCode", statusCode)
            }
            
            if (responseBody != null) {
                intent.putExtra("responseBody", responseBody)
            }
            
            if (responseHeaders != null) {
                val responseHeadersBundle = android.os.Bundle()
                responseHeaders.forEach { (key, value) ->
                    responseHeadersBundle.putString(key, value)
                }
                intent.putExtra("responseHeaders", responseHeadersBundle)
            }
            
            // Make the broadcast explicit by setting the target package
            // This makes it an explicit broadcast which works across apps
            intent.setPackage("com.example.flutter_analyzer")
            
            Log.d(TAG, "Sending explicit broadcast to com.example.flutter_analyzer")
            Log.d(TAG, "Intent action: ${intent.action}, package: ${intent.`package`}")
            
            // Send as explicit broadcast (works across apps on Android 8.0+)
            context.sendBroadcast(intent)
            Log.d(TAG, "✅ Broadcast sent successfully for package: $senderPackage")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to send network request to FlutterShield: ${e.message}", e)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
