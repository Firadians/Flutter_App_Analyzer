import 'package:flutter_analyzer/models/performance_metrics.dart';

class SessionComparison {
  final PerformanceSession session1;
  final PerformanceSession session2;
  final ComparisonMetrics metrics;

  SessionComparison({
    required this.session1,
    required this.session2,
    required this.metrics,
  });
}

class ComparisonMetrics {
  final int apiCallsDiff;
  final int rebuildsDiff;
  final double latencyDiff;
  final int securityIssuesDiff;
  final List<String> newApiEndpoints;
  final List<String> removedApiEndpoints;
  final Map<String, int> rebuildChanges;

  ComparisonMetrics({
    required this.apiCallsDiff,
    required this.rebuildsDiff,
    required this.latencyDiff,
    required this.securityIssuesDiff,
    required this.newApiEndpoints,
    required this.removedApiEndpoints,
    required this.rebuildChanges,
  });

  Map<String, dynamic> toJson() => {
        'apiCallsDiff': apiCallsDiff,
        'rebuildsDiff': rebuildsDiff,
        'latencyDiff': latencyDiff,
        'securityIssuesDiff': securityIssuesDiff,
        'newApiEndpoints': newApiEndpoints,
        'removedApiEndpoints': removedApiEndpoints,
        'rebuildChanges': rebuildChanges,
      };
}

class SessionComparisonService {
  SessionComparison compareSessions(
    PerformanceSession session1,
    PerformanceSession session2,
  ) {
    final apiCallsDiff = session2.totalApiCalls - session1.totalApiCalls;
    final rebuildsDiff = session2.totalRebuilds - session1.totalRebuilds;
    final latencyDiff = session2.averageApiLatency - session1.averageApiLatency;
    final securityIssuesDiff =
        session2.securityIssues.length - session1.securityIssues.length;

    final session1Endpoints = session1.networkRequests
        .where((r) => r.url.isNotEmpty)
        .map((r) => r.url)
        .toSet();
    final session2Endpoints = session2.networkRequests
        .where((r) => r.url.isNotEmpty)
        .map((r) => r.url)
        .toSet();

    final newEndpoints = session2Endpoints
        .difference(session1Endpoints)
        .toList();
    final removedEndpoints = session1Endpoints
        .difference(session2Endpoints)
        .toList();

    final rebuildChanges = <String, int>{};
    for (final widget in session2.widgetRebuilds) {
      final session1Widget = session1.widgetRebuilds.firstWhere(
        (w) => w.widgetName == widget.widgetName,
        orElse: () => WidgetRebuildInfo(
          widgetName: widget.widgetName,
          widgetType: widget.widgetType,
          rebuildCount: 0,
          firstRebuild: DateTime.now(),
          lastRebuild: DateTime.now(),
          reasons: [],
          averageRebuildTime: 0,
        ),
      );
      rebuildChanges[widget.widgetName] =
          widget.rebuildCount - session1Widget.rebuildCount;
    }

    final metrics = ComparisonMetrics(
      apiCallsDiff: apiCallsDiff,
      rebuildsDiff: rebuildsDiff,
      latencyDiff: latencyDiff,
      securityIssuesDiff: securityIssuesDiff,
      newApiEndpoints: newEndpoints,
      removedApiEndpoints: removedEndpoints,
      rebuildChanges: rebuildChanges,
    );

    return SessionComparison(
      session1: session1,
      session2: session2,
      metrics: metrics,
    );
  }
}

