package com.example.flutter_shield_monitor

import io.flutter.embedding.engine.plugins.FlutterPlugin

object FlutterShieldMonitorPluginRegistrant {
    fun registerWith(registry: FlutterPlugin.FlutterPluginRegistry) {
        if (alreadyRegisteredWith(registry)) {
            return
        }
        FlutterShieldMonitorPlugin().onAttachedToEngine(
            registry.registrarFor("com.example.flutter_shield_monitor") as FlutterPlugin.FlutterPluginBinding
        )
    }

    private fun alreadyRegisteredWith(registry: FlutterPlugin.FlutterPluginRegistry): Boolean {
        val key = "com.example.flutter_shield_monitor"
        if (registry.hasPlugin(key)) {
            return true
        }
        registry.registrarFor(key)
        return false
    }
}

