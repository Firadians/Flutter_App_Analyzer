import 'package:flutter/services.dart';

class FlutterShieldMonitor {
  static const MethodChannel _channel = MethodChannel('flutter_shield_monitor');

  static Future<void> initialize() async {
    try {
      await _channel.invokeMethod('initialize');
    } catch (e) {
      // Silently fail if FlutterShield is not installed
    }
  }

  static Future<void> sendNetworkRequest({
    required String method,
    required String url,
    Map<String, String>? headers,
    String? body,
    int? statusCode,
    String? responseBody,
    Map<String, String>? responseHeaders,
    required int duration,
  }) async {
    try {
      await _channel.invokeMethod('sendNetworkRequest', {
        'method': method,
        'url': url,
        'headers': headers,
        'body': body,
        'statusCode': statusCode,
        'responseBody': responseBody,
        'responseHeaders': responseHeaders,
        'duration': duration,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
      // Success - broadcast was sent (FlutterShield may or may not be listening)
    } catch (e) {
      // Method channel error - plugin not registered or FlutterShield not installed
      // This is OK - the broadcast will still be sent via native code
      // The native plugin will send the broadcast regardless of FlutterShield being installed
    }
  }
}

