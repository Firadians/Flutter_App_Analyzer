import 'package:flutter_analyzer/models/apk_info.dart';
import 'package:flutter_analyzer/models/plugin_info.dart';
import 'package:flutter_analyzer/models/recommendation.dart';
import 'package:flutter_analyzer/models/network_request.dart';

class AssetInfo {
  final String path;
  final int size;
  final String? type;

  AssetInfo({
    required this.path,
    required this.size,
    this.type,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'size': size,
        'type': type,
      };

  factory AssetInfo.fromJson(Map<String, dynamic> json) => AssetInfo(
        path: json['path'] as String,
        size: json['size'] as int,
        type: json['type'] as String?,
      );
}

class BinaryInfo {
  final String name;
  final int size;
  final String? architecture;

  BinaryInfo({
    required this.name,
    required this.size,
    this.architecture,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'size': size,
        'architecture': architecture,
      };

  factory BinaryInfo.fromJson(Map<String, dynamic> json) => BinaryInfo(
        name: json['name'] as String,
        size: json['size'] as int,
        architecture: json['architecture'] as String?,
      );
}

class AnalysisResult {
  final ApkInfo apkInfo;
  final List<PluginInfo> plugins;
  final List<AssetInfo> assets;
  final List<BinaryInfo> binaries;
  final List<Recommendation> recommendations;
  final List<SecurityRisk> securityRisks;
  final int totalSize;
  final int assetsSize;
  final int binariesSize;
  final DateTime analyzedAt;
  final Map<String, dynamic>? metadata;

  AnalysisResult({
    required this.apkInfo,
    required this.plugins,
    required this.assets,
    required this.binaries,
    required this.recommendations,
    this.securityRisks = const [],
    required this.totalSize,
    required this.assetsSize,
    required this.binariesSize,
    required this.analyzedAt,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'apkInfo': apkInfo.toJson(),
        'plugins': plugins.map((p) => p.toJson()).toList(),
        'assets': assets.map((a) => a.toJson()).toList(),
        'binaries': binaries.map((b) => b.toJson()).toList(),
        'recommendations': recommendations.map((r) => r.toJson()).toList(),
        'securityRisks': securityRisks.map((r) => r.toJson()).toList(),
        'totalSize': totalSize,
        'assetsSize': assetsSize,
        'binariesSize': binariesSize,
        'analyzedAt': analyzedAt.toIso8601String(),
        'metadata': metadata,
      };

  factory AnalysisResult.fromJson(Map<String, dynamic> json) => AnalysisResult(
        apkInfo: ApkInfo.fromJson(json['apkInfo'] as Map<String, dynamic>),
        plugins: (json['plugins'] as List)
            .map((p) => PluginInfo.fromJson(p as Map<String, dynamic>))
            .toList(),
        assets: (json['assets'] as List)
            .map((a) => AssetInfo.fromJson(a as Map<String, dynamic>))
            .toList(),
        binaries: (json['binaries'] as List)
            .map((b) => BinaryInfo.fromJson(b as Map<String, dynamic>))
            .toList(),
        recommendations: (json['recommendations'] as List)
            .map((r) => Recommendation.fromJson(r as Map<String, dynamic>))
            .toList(),
        securityRisks: json['securityRisks'] != null
            ? (json['securityRisks'] as List)
                .map((r) => SecurityRisk.fromJson(r as Map<String, dynamic>))
                .toList()
            : [],
        totalSize: json['totalSize'] as int,
        assetsSize: json['assetsSize'] as int,
        binariesSize: json['binariesSize'] as int,
        analyzedAt: DateTime.parse(json['analyzedAt'] as String),
        metadata: json['metadata'] as Map<String, dynamic>?,
      );
}

