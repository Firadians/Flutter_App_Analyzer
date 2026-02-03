package com.example.flutter_analyzer

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.util.Log
import io.flutter.plugin.common.EventChannel

class NetworkRequestReceiver(
    private var eventSink: EventChannel.EventSink?,
    private var monitoredPackageName: String?
) : BroadcastReceiver() {
    
    companion object {
        private const val TAG = "NetworkRequestReceiver"
        const val ACTION_NETWORK_REQUEST = "com.example.flutter_analyzer.NETWORK_REQUEST"
    }

    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "onReceive called with action: ${intent.action}")
        if (intent.action != ACTION_NETWORK_REQUEST) {
            Log.d(TAG, "Action mismatch. Expected: $ACTION_NETWORK_REQUEST, Got: ${intent.action}")
            return
        }
        
        try {
            // Get package name from intent extra (set by FlutterShieldMonitorPlugin)
            val packageNameFromExtra = intent.getStringExtra("packageName")
            val packageNameFromIntent = intent.`package`
            val packageName = packageNameFromExtra 
                ?: packageNameFromIntent
                ?: context.packageManager.getNameForUid(intent.getIntExtra("android.uid", -1))
                ?: "unknown"
            
            Log.d(TAG, "Received broadcast - Package: $packageName (from extra: $packageNameFromExtra, from intent: $packageNameFromIntent)")
            Log.d(TAG, "Currently monitoring: $monitoredPackageName")
            
            // Filter by monitored package name
            if (monitoredPackageName != null && packageName != monitoredPackageName) {
                Log.d(TAG, "❌ FILTERED OUT: Request from $packageName (monitoring $monitoredPackageName)")
                return
            }
            
            Log.d(TAG, "✅ ACCEPTED: Request from $packageName matches monitored package")
            
            val method = intent.getStringExtra("method") ?: return
            val url = intent.getStringExtra("url") ?: return
            val duration = intent.getIntExtra("duration", 0)
            val timestamp = intent.getLongExtra("timestamp", System.currentTimeMillis())
            
            val headersBundle = intent.getBundleExtra("headers")
            val headers = if (headersBundle != null) {
                headersBundle.keySet().associateWith { headersBundle.getString(it) ?: "" }
            } else {
                null
            }
            
            val body = intent.getStringExtra("body")
            val statusCode = if (intent.hasExtra("statusCode")) intent.getIntExtra("statusCode", -1) else null
            val responseBody = intent.getStringExtra("responseBody")
            
            val responseHeadersBundle = intent.getBundleExtra("responseHeaders")
            val responseHeaders = if (responseHeadersBundle != null) {
                responseHeadersBundle.keySet().associateWith { responseHeadersBundle.getString(it) ?: "" }
            } else {
                null
            }
            
            val appInfo = getAppInfo(context, packageName ?: "")
            
            val networkData = mutableMapOf<String, Any>(
                "id" to "${timestamp}_${packageName}",
                "method" to method,
                "url" to url,
                "headers" to (headers ?: emptyMap<String, String>()),
                "body" to (body ?: ""),
                "statusCode" to (statusCode ?: -1),
                "responseBody" to (responseBody ?: ""),
                "responseHeaders" to (responseHeaders ?: emptyMap<String, String>()),
                "duration" to duration,
                "timestamp" to timestamp,
                "packageName" to packageName,
                "appName" to (appInfo["appName"] as? String ?: "Unknown")
            )
            
            Log.d(TAG, "Sending to Flutter: $method $url from $packageName (eventSink: ${if (eventSink != null) "available" else "null"})")
            eventSink?.success(networkData) ?: Log.w(TAG, "⚠️ eventSink is null! Cannot send data to Flutter")
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error processing network request broadcast: ${e.message}", e)
        }
    }
    
    private fun getAppInfo(context: Context, packageName: String): Map<String, String> {
        return try {
            if (packageName.isEmpty()) {
                return mapOf("packageName" to "unknown", "appName" to "Unknown")
            }
            
            val packageManager = context.packageManager
            val appInfo = packageManager.getApplicationInfo(packageName, 0)
            val appName = packageManager.getApplicationLabel(appInfo).toString()
            mapOf("packageName" to packageName, "appName" to appName)
        } catch (e: Exception) {
            mapOf("packageName" to packageName, "appName" to "Unknown")
        }
    }
    
    fun updateEventSink(newEventSink: EventChannel.EventSink?) {
        Log.d(TAG, "updateEventSink called: ${if (newEventSink != null) "new sink provided" else "sink cleared"}")
        eventSink = newEventSink
    }
    
    fun updateMonitoredPackage(packageName: String?) {
        Log.d(TAG, "updateMonitoredPackage called: $packageName")
        monitoredPackageName = packageName
    }
}

