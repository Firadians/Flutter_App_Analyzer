import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_analyzer/models/qa_automation.dart';
import 'package:flutter_analyzer/models/network_request.dart';

class QaAutomationService {
  static const MethodChannel _channel = MethodChannel('flutter_shield/qa');

  Future<void> captureScreenshot({
    required String trigger,
    String? networkRequestId,
    String? errorMessage,
    Map<String, dynamic>? context,
  }) async {
    try {
      final screenshotBytes = await _channel.invokeMethod<Uint8List>('captureScreenshot');
      if (screenshotBytes != null) {
        final dir = await getApplicationDocumentsDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final file = File('${dir.path}/screenshot_$timestamp.png');
        await file.writeAsBytes(screenshotBytes);

        final event = ScreenshotEvent(
          id: 'screenshot_$timestamp',
          timestamp: DateTime.now(),
          trigger: trigger,
          networkRequestId: networkRequestId,
          errorMessage: errorMessage,
          filePath: file.path,
          context: context,
        );

        await _saveScreenshotEvent(event);
      }
    } catch (e) {
    }
  }

  Future<void> _saveScreenshotEvent(ScreenshotEvent event) async {
    final prefs = await SharedPreferences.getInstance();
    final events = await getScreenshotEvents();
    events.add(event);
    
    final jsonList = events.map((e) => e.toJson()).toList();
    await prefs.setString('screenshot_events', jsonEncode(jsonList));
  }

  Future<List<ScreenshotEvent>> getScreenshotEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('screenshot_events');
    
    if (jsonString == null) return [];
    
    try {
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => ScreenshotEvent.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> addMockRule(MockRule rule) async {
    try {
      await _channel.invokeMethod('addMockRule', rule.toJson());
    } catch (e) {
    }
  }

  Future<void> removeMockRule(String ruleId) async {
    try {
      await _channel.invokeMethod('removeMockRule', {'id': ruleId});
    } catch (e) {
    }
  }

  Future<List<MockRule>> getMockRules() async {
    try {
      final result = await _channel.invokeMethod<List>('getMockRules');
      if (result == null) return [];
      
      return result
          .map((item) => MockRule.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> addNetworkRule(NetworkRule rule) async {
    try {
      await _channel.invokeMethod('addNetworkRule', rule.toJson());
    } catch (e) {
    }
  }

  Future<List<NetworkRule>> getNetworkRules() async {
    try {
      final result = await _channel.invokeMethod<List>('getNetworkRules');
      if (result == null) return [];
      
      return result
          .map((item) => NetworkRule.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> onNetworkRequest(NetworkRequest request) async {
    if (request.statusCode != null && request.statusCode! >= 500) {
      await captureScreenshot(
        trigger: 'api_error',
        networkRequestId: request.id,
        errorMessage: 'HTTP ${request.statusCode}',
        context: {
          'url': request.url,
          'method': request.method,
        },
      );
    }

    if (request.duration > 1000) {
      await captureScreenshot(
        trigger: 'slow_api',
        networkRequestId: request.id,
        context: {
          'url': request.url,
          'duration': request.duration,
        },
      );
    }
  }
}

