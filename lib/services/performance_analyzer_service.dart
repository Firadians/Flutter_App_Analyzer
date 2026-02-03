import 'package:flutter_analyzer/models/analysis_result.dart';
import 'package:flutter_analyzer/models/recommendation.dart';

class PerformanceAnalyzerService {
  List<Recommendation> analyze(AnalysisResult result) {
    final recommendations = <Recommendation>[];

    recommendations.addAll(_analyzeAssetSize(result));
    recommendations.addAll(_analyzeBinarySize(result));
    recommendations.addAll(_analyzePlugins(result));
    recommendations.addAll(_analyzeTotalSize(result));

    return recommendations;
  }

  List<Recommendation> _analyzeAssetSize(AnalysisResult result) {
    final recommendations = <Recommendation>[];
    final totalAssetsSize = result.assetsSize;
    final largeAssets = result.assets.where((a) => a.size > 1024 * 1024).toList();

    if (totalAssetsSize > 50 * 1024 * 1024) {
      recommendations.add(Recommendation(
        id: 'large_assets_total',
        title: 'Large Total Asset Size',
        description: 'Total assets size is ${(totalAssetsSize / (1024 * 1024)).toStringAsFixed(2)} MB. Consider optimizing images and removing unused assets.',
        type: RecommendationType.size,
        severity: RecommendationSeverity.high,
        fixSuggestion: 'Use image compression tools, remove unused assets, and consider lazy loading for large images.',
      ));
    }

    if (largeAssets.isNotEmpty) {
      recommendations.add(Recommendation(
        id: 'large_individual_assets',
        title: 'Large Individual Assets Detected',
        description: 'Found ${largeAssets.length} assets larger than 1MB. Large assets can impact app startup time and memory usage.',
        type: RecommendationType.performance,
        severity: RecommendationSeverity.medium,
        fixSuggestion: 'Compress large images, use WebP format, or implement progressive loading.',
        metadata: {
          'largeAssets': largeAssets.map((a) => {
            'path': a.path,
            'size': a.size,
          }).toList(),
        },
      ));
    }

    return recommendations;
  }

  List<Recommendation> _analyzeBinarySize(AnalysisResult result) {
    final recommendations = <Recommendation>[];
    final totalBinariesSize = result.binariesSize;
    final architectures = result.binaries.map((b) => b.architecture).whereType<String>().toSet();

    if (architectures.length > 2) {
      recommendations.add(Recommendation(
        id: 'multiple_architectures',
        title: 'Multiple Native Architectures',
        description: 'App includes binaries for ${architectures.length} architectures. This increases APK size significantly.',
        type: RecommendationType.size,
        severity: RecommendationSeverity.medium,
        fixSuggestion: 'Consider using App Bundle (AAB) format to deliver architecture-specific binaries, or remove support for less common architectures.',
      ));
    }

    if (totalBinariesSize > 20 * 1024 * 1024) {
      recommendations.add(Recommendation(
        id: 'large_binaries',
        title: 'Large Native Binary Size',
        description: 'Native binaries total ${(totalBinariesSize / (1024 * 1024)).toStringAsFixed(2)} MB. Review native dependencies.',
        type: RecommendationType.size,
        severity: RecommendationSeverity.medium,
        fixSuggestion: 'Review native plugins and consider alternatives with smaller footprints.',
      ));
    }

    return recommendations;
  }

  List<Recommendation> _analyzePlugins(AnalysisResult result) {
    final recommendations = <Recommendation>[];
    final performanceCriticalPlugins = result.plugins
        .where((p) => p.isPerformanceCritical == true)
        .toList();

    if (performanceCriticalPlugins.length > 5) {
      recommendations.add(Recommendation(
        id: 'too_many_critical_plugins',
        title: 'Many Performance-Critical Plugins',
        description: 'App uses ${performanceCriticalPlugins.length} performance-critical plugins. This may impact startup time and battery life.',
        type: RecommendationType.performance,
        severity: RecommendationSeverity.medium,
        fixSuggestion: 'Review if all plugins are necessary. Consider lazy initialization for non-essential plugins.',
        metadata: {
          'plugins': performanceCriticalPlugins.map((p) => p.name).toList(),
        },
      ));
    }

    final heavyPlugins = ['firebase', 'google_maps', 'camera'];
    final foundHeavyPlugins = result.plugins
        .where((p) => heavyPlugins.any((heavy) => p.name.toLowerCase().contains(heavy)))
        .toList();

    if (foundHeavyPlugins.isNotEmpty) {
      for (final plugin in foundHeavyPlugins) {
        recommendations.add(Recommendation(
          id: 'heavy_plugin_${plugin.name}',
          title: 'Heavy Plugin Detected: ${plugin.name}',
          description: '${plugin.name} is a heavy plugin that can impact performance. Ensure it\'s used efficiently.',
          type: RecommendationType.performance,
          severity: RecommendationSeverity.low,
          fixSuggestion: 'Initialize this plugin only when needed, use lazy loading, and follow best practices for ${plugin.name}.',
        ));
      }
    }

    return recommendations;
  }

  List<Recommendation> _analyzeTotalSize(AnalysisResult result) {
    final recommendations = <Recommendation>[];
    final totalSizeMB = result.totalSize / (1024 * 1024);

    if (totalSizeMB > 100) {
      recommendations.add(Recommendation(
        id: 'very_large_apk',
        title: 'Very Large APK Size',
        description: 'APK size is ${totalSizeMB.toStringAsFixed(2)} MB. Large APKs can discourage downloads and impact installation time.',
        type: RecommendationType.size,
        severity: RecommendationSeverity.high,
        fixSuggestion: 'Use Android App Bundle (AAB), enable ProGuard/R8, remove unused resources, and optimize assets.',
      ));
    } else if (totalSizeMB > 50) {
      recommendations.add(Recommendation(
        id: 'large_apk',
        title: 'Large APK Size',
        description: 'APK size is ${totalSizeMB.toStringAsFixed(2)} MB. Consider optimization to improve user experience.',
        type: RecommendationType.size,
        severity: RecommendationSeverity.medium,
        fixSuggestion: 'Review assets, enable code shrinking, and consider using App Bundle format.',
      ));
    }

    return recommendations;
  }

  Recommendation generateConstRecommendation(String widgetName, String filePath) {
    return Recommendation(
      id: 'const_widget_${widgetName}',
      title: 'Use const Constructor',
      description: 'Widget "$widgetName" can be made const for better performance.',
      type: RecommendationType.performance,
      severity: RecommendationSeverity.low,
      codeExample: '// Instead of:\nWidget build() => MyWidget();\n\n// Use:\nWidget build() => const MyWidget();',
      fixSuggestion: 'Add const keyword to the widget constructor if all its properties are compile-time constants.',
      metadata: {
        'widgetName': widgetName,
        'filePath': filePath,
      },
    );
  }
}

