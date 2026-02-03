class PluginInfo {
  final String name;
  final String? version;
  final String? description;
  final int usageCount;
  final List<String>? categories;
  final bool? isPerformanceCritical;

  PluginInfo({
    required this.name,
    this.version,
    this.description,
    this.usageCount = 0,
    this.categories,
    this.isPerformanceCritical,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'version': version,
        'description': description,
        'usageCount': usageCount,
        'categories': categories,
        'isPerformanceCritical': isPerformanceCritical,
      };

  factory PluginInfo.fromJson(Map<String, dynamic> json) => PluginInfo(
        name: json['name'] as String,
        version: json['version'] as String?,
        description: json['description'] as String?,
        usageCount: json['usageCount'] as int? ?? 0,
        categories: json['categories'] != null
            ? List<String>.from(json['categories'] as List)
            : null,
        isPerformanceCritical: json['isPerformanceCritical'] as bool?,
      );
}

