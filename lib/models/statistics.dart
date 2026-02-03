class PluginStatistics {
  final String pluginName;
  final int usageCount;
  final double usagePercentage;
  final List<String> usedInPackages;
  final DateTime? firstSeen;
  final DateTime? lastSeen;

  PluginStatistics({
    required this.pluginName,
    required this.usageCount,
    required this.usagePercentage,
    required this.usedInPackages,
    this.firstSeen,
    this.lastSeen,
  });

  Map<String, dynamic> toJson() => {
        'pluginName': pluginName,
        'usageCount': usageCount,
        'usagePercentage': usagePercentage,
        'usedInPackages': usedInPackages,
        'firstSeen': firstSeen?.toIso8601String(),
        'lastSeen': lastSeen?.toIso8601String(),
      };

  factory PluginStatistics.fromJson(Map<String, dynamic> json) =>
      PluginStatistics(
        pluginName: json['pluginName'] as String,
        usageCount: json['usageCount'] as int,
        usagePercentage: json['usagePercentage'] as double,
        usedInPackages: List<String>.from(json['usedInPackages'] as List),
        firstSeen: json['firstSeen'] != null
            ? DateTime.parse(json['firstSeen'] as String)
            : null,
        lastSeen: json['lastSeen'] != null
            ? DateTime.parse(json['lastSeen'] as String)
            : null,
      );
}

class FlutterTrend {
  final String trendName;
  final String description;
  final List<String> relatedPlugins;
  final double adoptionRate;
  final String? category;

  FlutterTrend({
    required this.trendName,
    required this.description,
    required this.relatedPlugins,
    required this.adoptionRate,
    this.category,
  });

  Map<String, dynamic> toJson() => {
        'trendName': trendName,
        'description': description,
        'relatedPlugins': relatedPlugins,
        'adoptionRate': adoptionRate,
        'category': category,
      };

  factory FlutterTrend.fromJson(Map<String, dynamic> json) => FlutterTrend(
        trendName: json['trendName'] as String,
        description: json['description'] as String,
        relatedPlugins: List<String>.from(json['relatedPlugins'] as List),
        adoptionRate: json['adoptionRate'] as double,
        category: json['category'] as String?,
      );
}

