import 'package:flutter_analyzer/models/network_request.dart';

class WidgetRebuildInfo {
  final String widgetName;
  final String widgetType;
  final int rebuildCount;
  final DateTime firstRebuild;
  final DateTime lastRebuild;
  final List<RebuildReason> reasons;
  final int averageRebuildTime;

  WidgetRebuildInfo({
    required this.widgetName,
    required this.widgetType,
    required this.rebuildCount,
    required this.firstRebuild,
    required this.lastRebuild,
    required this.reasons,
    required this.averageRebuildTime,
  });

  Map<String, dynamic> toJson() => {
        'widgetName': widgetName,
        'widgetType': widgetType,
        'rebuildCount': rebuildCount,
        'firstRebuild': firstRebuild.toIso8601String(),
        'lastRebuild': lastRebuild.toIso8601String(),
        'reasons': reasons.map((r) => r.toJson()).toList(),
        'averageRebuildTime': averageRebuildTime,
      };

  factory WidgetRebuildInfo.fromJson(Map<String, dynamic> json) =>
      WidgetRebuildInfo(
        widgetName: json['widgetName'] as String,
        widgetType: json['widgetType'] as String,
        rebuildCount: json['rebuildCount'] as int,
        firstRebuild: DateTime.parse(json['firstRebuild'] as String),
        lastRebuild: DateTime.parse(json['lastRebuild'] as String),
        reasons: (json['reasons'] as List)
            .map((r) => RebuildReason.fromJson(r as Map<String, dynamic>))
            .toList(),
        averageRebuildTime: json['averageRebuildTime'] as int,
      );
}

class RebuildReason {
  final String reason;
  final DateTime timestamp;
  final String? stackTrace;

  RebuildReason({
    required this.reason,
    required this.timestamp,
    this.stackTrace,
  });

  Map<String, dynamic> toJson() => {
        'reason': reason,
        'timestamp': timestamp.toIso8601String(),
        'stackTrace': stackTrace,
      };

  factory RebuildReason.fromJson(Map<String, dynamic> json) => RebuildReason(
        reason: json['reason'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        stackTrace: json['stackTrace'] as String?,
      );
}

class PerformanceSession {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final List<NetworkRequest> networkRequests;
  final List<WidgetRebuildInfo> widgetRebuilds;
  final Map<String, dynamic>? metadata;
  final List<SecurityRisk> securityIssues;
  final int totalApiCalls;
  final int totalRebuilds;
  final double averageApiLatency;
  final int? screenshotCount;

  PerformanceSession({
    required this.id,
    required this.startTime,
    this.endTime,
    required this.networkRequests,
    required this.widgetRebuilds,
    this.metadata,
    required this.securityIssues,
    required this.totalApiCalls,
    required this.totalRebuilds,
    required this.averageApiLatency,
    this.screenshotCount,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'networkRequests': networkRequests.map((r) => r.toJson()).toList(),
        'widgetRebuilds': widgetRebuilds.map((w) => w.toJson()).toList(),
        'metadata': metadata,
        'securityIssues': securityIssues.map((s) => s.toJson()).toList(),
        'totalApiCalls': totalApiCalls,
        'totalRebuilds': totalRebuilds,
        'averageApiLatency': averageApiLatency,
        'screenshotCount': screenshotCount,
      };

  factory PerformanceSession.fromJson(Map<String, dynamic> json) =>
      PerformanceSession(
        id: json['id'] as String,
        startTime: DateTime.parse(json['startTime'] as String),
        endTime: json['endTime'] != null
            ? DateTime.parse(json['endTime'] as String)
            : null,
        networkRequests: (json['networkRequests'] as List?)
                ?.map((r) => NetworkRequest.fromJson(r as Map<String, dynamic>))
                .toList() ??
            [],
        widgetRebuilds: (json['widgetRebuilds'] as List)
            .map((w) => WidgetRebuildInfo.fromJson(w as Map<String, dynamic>))
            .toList(),
        metadata: json['metadata'] as Map<String, dynamic>?,
        securityIssues: (json['securityIssues'] as List?)
                ?.map((s) => SecurityRisk.fromJson(s as Map<String, dynamic>))
                .toList() ??
            [],
        totalApiCalls: json['totalApiCalls'] as int,
        totalRebuilds: json['totalRebuilds'] as int,
        averageApiLatency: json['averageApiLatency'] as double,
        screenshotCount: json['screenshotCount'] as int?,
      );
}

