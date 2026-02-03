import 'dart:async';
import 'package:flutter/services.dart';

class SystemPerformanceMetrics {
  final String packageName;
  final String appName;
  final double cpuUsage;
  final double memoryUsedMB;
  final double memoryPercent;
  final int? frameRate;
  final DateTime timestamp;

  SystemPerformanceMetrics({
    required this.packageName,
    required this.appName,
    required this.cpuUsage,
    required this.memoryUsedMB,
    required this.memoryPercent,
    this.frameRate,
    required this.timestamp,
  });

  factory SystemPerformanceMetrics.fromJson(Map<String, dynamic> json) {
    return SystemPerformanceMetrics(
      packageName: json['packageName'] as String? ?? 'unknown',
      appName: json['appName'] as String? ?? 'Unknown',
      cpuUsage: (json['cpuUsage'] as num?)?.toDouble() ?? 0.0,
      memoryUsedMB: (json['memoryUsedMB'] as num?)?.toDouble() ?? 0.0,
      memoryPercent: (json['memoryPercent'] as num?)?.toDouble() ?? 0.0,
      frameRate: json['frameRate'] as int?,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        json['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

class SystemPerformanceService {
  static const MethodChannel _channel = MethodChannel('flutter_shield/performance');
  static const EventChannel _eventChannel = EventChannel('flutter_shield/performance_stream');

  final StreamController<SystemPerformanceMetrics> _metricsController =
      StreamController<SystemPerformanceMetrics>.broadcast();

  Stream<SystemPerformanceMetrics> get performanceMetrics => _metricsController.stream;

  bool _isMonitoring = false;

  Future<SystemPerformanceMetrics?> getAppPerformance(String packageName) async {
    try {
      final result = await _channel.invokeMethod<Map>('getAppPerformance', {
        'packageName': packageName,
      });
      if (result != null) {
        final resultMap = <String, dynamic>{};
        result.forEach((key, value) {
          resultMap[key.toString()] = value;
        });
        return SystemPerformanceMetrics.fromJson(resultMap);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> startMonitoring(String packageName) async {
    try {
      if (_isMonitoring) {
        await stopMonitoring();
      }

      final result = await _channel.invokeMethod<bool>('startPerformanceMonitoring', {
        'packageName': packageName,
      });

      if (result == true) {
        _isMonitoring = true;
        _listenToPerformanceEvents();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> stopMonitoring() async {
    try {
      final result = await _channel.invokeMethod<bool>('stopPerformanceMonitoring');
      if (result == true) {
        _isMonitoring = false;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  void _listenToPerformanceEvents() {
    _eventChannel.receiveBroadcastStream().listen(
      (event) {
        try {
          if (event is Map) {
            final eventMap = <String, dynamic>{};
            event.forEach((key, value) {
              eventMap[key.toString()] = value;
            });
            final metrics = SystemPerformanceMetrics.fromJson(eventMap);
            _metricsController.add(metrics);
          }
        } catch (e) {
          // Log error but don't block stream
        }
      },
      onError: (error) {
        // Log error
      },
    );
  }

  void dispose() {
    stopMonitoring();
    _metricsController.close();
  }
}

