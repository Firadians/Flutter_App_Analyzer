import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_analyzer/models/network_request.dart';

class NetworkMonitorService {
  static const MethodChannel _channel = MethodChannel('flutter_shield/network');
  static const EventChannel _eventChannel = EventChannel('flutter_shield/network_stream');

  final StreamController<NetworkRequest> _requestController =
      StreamController<NetworkRequest>.broadcast();
  
  Stream<NetworkRequest> get networkRequests => _requestController.stream;
  
  bool _isMonitoring = false;

  Future<bool> requestVpnPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestVpnPermission');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> startMonitoring({String? packageName}) async {
    try {
      print('🔵 [NetworkMonitorService] Starting monitoring for package: $packageName');
      final result = await _channel.invokeMethod<bool>('startMonitoring', {
        'packageName': packageName,
      });
      if (result == true) {
        _isMonitoring = true;
        print('✅ [NetworkMonitorService] Monitoring started, listening to events...');
        _listenToNetworkEvents();
        return true;
      }
      print('❌ [NetworkMonitorService] Monitoring start returned false');
      return false;
    } catch (e) {
      print('❌ [NetworkMonitorService] Error starting monitoring: $e');
      return false;
    }
  }

  Future<bool> stopMonitoring() async {
    try {
      final result = await _channel.invokeMethod<bool>('stopMonitoring');
      if (result == true) {
        _isMonitoring = false;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  void _listenToNetworkEvents() {
    print('🔵 [NetworkMonitorService] Setting up event stream listener...');
    _eventChannel.receiveBroadcastStream().listen(
      (event) {
        try {
          print('✅ [NetworkMonitorService] Received network event!');
          final data = Map<String, dynamic>.from(event);
          
          final method = data['method'] as String? ?? 'UNKNOWN';
          final url = data['url'] as String? ?? '';
          final packageName = data['packageName'] as String?;
          print('📦 [NetworkMonitorService] Event details: $method $url from $packageName');
          
          final headers = data['headers'] != null
              ? Map<String, String>.from(data['headers'] as Map)
              : null;
          
          final responseHeaders = data['responseHeaders'] != null
              ? Map<String, String>.from(data['responseHeaders'] as Map)
              : null;
          
          final statusCode = data['statusCode'] as int?;
          final request = NetworkRequest(
            id: data['id'] as String? ?? '${DateTime.now().millisecondsSinceEpoch}',
            method: method,
            url: url,
            headers: headers,
            body: data['body'] as String?,
            statusCode: statusCode != null && statusCode > 0 ? statusCode : null,
            responseBody: data['responseBody'] as String?,
            responseHeaders: responseHeaders,
            duration: data['duration'] as int? ?? 0,
            timestamp: data['timestamp'] != null
                ? DateTime.fromMillisecondsSinceEpoch(data['timestamp'] as int)
                : DateTime.now(),
            packageName: packageName,
            appName: data['appName'] as String?,
          );
          _requestController.add(request);
          print('✅ [NetworkMonitorService] Network request added to stream: $method $url');
        } catch (e) {
          print('❌ [NetworkMonitorService] Error processing network event: $e');
        }
      },
      onError: (error) {
        print('❌ [NetworkMonitorService] Event stream error: $error');
      },
      onDone: () {
        print('⚠️ [NetworkMonitorService] Event stream closed');
      },
      cancelOnError: false,
    );
    print('✅ [NetworkMonitorService] Event stream listener set up');
  }

  Future<List<WidgetApiCorrelation>> getWidgetApiCorrelations() async {
    try {
      final result = await _channel.invokeMethod<List>('getWidgetApiCorrelations');
      if (result == null) return [];
      
      return result
          .map((item) => WidgetApiCorrelation.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<NetworkRequest>> getNetworkHistory({int? limit}) async {
    try {
      final result = await _channel.invokeMethod<List>('getNetworkHistory', {
        'limit': limit,
      });
      if (result == null) return [];
      
      return result
          .map((item) => NetworkRequest.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  bool get isMonitoring => _isMonitoring;

  void dispose() {
    _requestController.close();
  }
}

