import 'package:flutter_analyzer/models/performance_metrics.dart';

class PerformanceMonitorService {
  final Map<String, WidgetRebuildInfo> _widgetRebuilds = {};
  final List<RebuildReason> _rebuildReasons = [];

  void trackWidgetRebuild(String widgetName, String widgetType, String reason) {
    final now = DateTime.now();
    final key = widgetName;

    if (_widgetRebuilds.containsKey(key)) {
      final existing = _widgetRebuilds[key]!;
      _widgetRebuilds[key] = WidgetRebuildInfo(
        widgetName: widgetName,
        widgetType: widgetType,
        rebuildCount: existing.rebuildCount + 1,
        firstRebuild: existing.firstRebuild,
        lastRebuild: now,
        reasons: [
          ...existing.reasons,
          RebuildReason(
            reason: reason,
            timestamp: now,
          ),
        ],
        averageRebuildTime: existing.averageRebuildTime,
      );
    } else {
      _widgetRebuilds[key] = WidgetRebuildInfo(
        widgetName: widgetName,
        widgetType: widgetType,
        rebuildCount: 1,
        firstRebuild: now,
        lastRebuild: now,
        reasons: [
          RebuildReason(
            reason: reason,
            timestamp: now,
          ),
        ],
        averageRebuildTime: 0,
      );
    }

    _rebuildReasons.add(
      RebuildReason(
        reason: reason,
        timestamp: now,
        stackTrace: reason,
      ),
    );
  }

  List<WidgetRebuildInfo> getWidgetRebuilds() {
    return _widgetRebuilds.values.toList();
  }

  WidgetRebuildInfo? getWidgetRebuildInfo(String widgetName) {
    return _widgetRebuilds[widgetName];
  }

  Map<String, int> getRebuildHeatmap() {
    final heatmap = <String, int>{};
    for (final entry in _widgetRebuilds.entries) {
      heatmap[entry.key] = entry.value.rebuildCount;
    }
    return heatmap;
  }

  void reset() {
    _widgetRebuilds.clear();
    _rebuildReasons.clear();
  }

  int getTotalRebuilds() {
    return _widgetRebuilds.values.fold(0, (sum, info) => sum + info.rebuildCount);
  }
}

