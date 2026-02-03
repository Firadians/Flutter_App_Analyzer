import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_analyzer/models/analysis_result.dart';
import 'package:flutter_analyzer/models/statistics.dart';

class StatisticsService {
  static const String _keyAnalyzedApps = 'analyzed_apps';
  static const String _keyPluginStats = 'plugin_statistics';

  Future<void> saveAnalysisResult(AnalysisResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final analyzedApps = await getAnalyzedApps();
    
    analyzedApps.add(result);
    
    final jsonList = analyzedApps.map((r) => r.toJson()).toList();
    await prefs.setString(_keyAnalyzedApps, jsonEncode(jsonList));
    
    await _updatePluginStatistics(result);
  }

  Future<List<AnalysisResult>> getAnalyzedApps() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyAnalyzedApps);
    
    if (jsonString == null) return [];
    
    try {
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => AnalysisResult.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> _updatePluginStatistics(AnalysisResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final existingStats = await getPluginStatistics();
    
    final pluginMap = <String, PluginStatistics>{};
    
    for (final stat in existingStats) {
      pluginMap[stat.pluginName] = stat;
    }
    
    for (final plugin in result.plugins) {
      if (pluginMap.containsKey(plugin.name)) {
        final existing = pluginMap[plugin.name]!;
        final updatedPackages = List<String>.from(existing.usedInPackages);
        if (!updatedPackages.contains(result.apkInfo.packageName)) {
          updatedPackages.add(result.apkInfo.packageName);
        }
        
        pluginMap[plugin.name] = PluginStatistics(
          pluginName: plugin.name,
          usageCount: updatedPackages.length,
          usagePercentage: 0,
          usedInPackages: updatedPackages,
          firstSeen: existing.firstSeen,
          lastSeen: DateTime.now(),
        );
      } else {
        pluginMap[plugin.name] = PluginStatistics(
          pluginName: plugin.name,
          usageCount: 1,
          usagePercentage: 0,
          usedInPackages: [result.apkInfo.packageName],
          firstSeen: DateTime.now(),
          lastSeen: DateTime.now(),
        );
      }
    }
    
    final totalApps = (await getAnalyzedApps()).length;
    final updatedStats = pluginMap.values.map((stat) {
      return PluginStatistics(
        pluginName: stat.pluginName,
        usageCount: stat.usageCount,
        usagePercentage: totalApps > 0 ? (stat.usageCount / totalApps) * 100 : 0,
        usedInPackages: stat.usedInPackages,
        firstSeen: stat.firstSeen,
        lastSeen: stat.lastSeen,
      );
    }).toList();
    
    final jsonList = updatedStats.map((s) => s.toJson()).toList();
    await prefs.setString(_keyPluginStats, jsonEncode(jsonList));
  }

  Future<List<PluginStatistics>> getPluginStatistics() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyPluginStats);
    
    if (jsonString == null) return [];
    
    try {
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => PluginStatistics.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<PluginStatistics>> getTopPlugins({int limit = 10}) async {
    final stats = await getPluginStatistics();
    stats.sort((a, b) => b.usageCount.compareTo(a.usageCount));
    return stats.take(limit).toList();
  }

  Future<List<FlutterTrend>> getFlutterTrends() async {
    final stats = await getPluginStatistics();
    final trends = <FlutterTrend>[];
    
    final categories = <String, List<String>>{};
    
    for (final stat in stats) {
      final category = _categorizePlugin(stat.pluginName);
      if (!categories.containsKey(category)) {
        categories[category] = [];
      }
      categories[category]!.add(stat.pluginName);
    }
    
    for (final entry in categories.entries) {
      final categoryPlugins = entry.value;
      final totalUsage = categoryPlugins.fold<int>(
        0,
        (sum, pluginName) {
          final stat = stats.firstWhere(
            (s) => s.pluginName == pluginName,
            orElse: () => PluginStatistics(
              pluginName: pluginName,
              usageCount: 0,
              usagePercentage: 0,
              usedInPackages: [],
            ),
          );
          return sum + stat.usageCount;
        },
      );
      
      final totalApps = (await getAnalyzedApps()).length;
      final adoptionRate = totalApps > 0 
          ? (totalUsage / (totalApps * categoryPlugins.length)) * 100.0 
          : 0.0;
      
      if (adoptionRate > 10) {
        trends.add(FlutterTrend(
          trendName: '${entry.key} Plugins',
          description: '${entry.key} plugins are widely adopted in Flutter apps',
          relatedPlugins: categoryPlugins,
          adoptionRate: adoptionRate,
          category: entry.key,
        ));
      }
    }
    
    return trends;
  }

  String _categorizePlugin(String pluginName) {
    final name = pluginName.toLowerCase();
    
    if (name.contains('firebase') || name.contains('cloud')) return 'Cloud Services';
    if (name.contains('http') || name.contains('api') || name.contains('network')) return 'Networking';
    if (name.contains('image') || name.contains('photo') || name.contains('camera')) return 'Media';
    if (name.contains('location') || name.contains('map') || name.contains('geoloc')) return 'Location';
    if (name.contains('storage') || name.contains('database') || name.contains('sql')) return 'Storage';
    if (name.contains('auth') || name.contains('login') || name.contains('oauth')) return 'Authentication';
    if (name.contains('ui') || name.contains('theme') || name.contains('design')) return 'UI/Design';
    if (name.contains('state') || name.contains('provider') || name.contains('bloc')) return 'State Management';
    
    return 'Other';
  }

  Future<void> clearStatistics() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAnalyzedApps);
    await prefs.remove(_keyPluginStats);
  }
}

