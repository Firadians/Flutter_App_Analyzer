import 'dart:io';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart' as xml;
import 'package:flutter_analyzer/models/apk_info.dart';
import 'package:flutter_analyzer/models/plugin_info.dart';
import 'package:flutter_analyzer/models/analysis_result.dart';

class ApkParserService {

  Future<AnalysisResult?> parseApk(ApkInfo apkInfo) async {
    try {
      if (apkInfo.filePath == null) return null;

      final file = File(apkInfo.filePath!);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      final plugins = <PluginInfo>[];
      final assets = <AssetInfo>[];
      final binaries = <BinaryInfo>[];
      int assetsSize = 0;
      int binariesSize = 0;

      for (final file in archive) {
        final fileName = file.name;

        if (fileName.startsWith('assets/flutter_assets/')) {
          final content = file.content as List<int>;
          final size = content.length;
          assetsSize += size;
          assets.add(AssetInfo(
            path: fileName,
            size: size,
            type: _getAssetType(fileName),
          ));
        }

        if (fileName.startsWith('lib/') && fileName.endsWith('.so')) {
          final content = file.content as List<int>;
          final size = content.length;
          binariesSize += size;
          binaries.add(BinaryInfo(
            name: fileName,
            size: size,
            architecture: _extractArchitecture(fileName),
          ));
        }

        if (fileName == 'AndroidManifest.xml') {
          final content = file.content as List<int>;
          final manifestContent = String.fromCharCodes(content);
          final detectedPlugins = _extractPluginsFromManifest(manifestContent);
          plugins.addAll(detectedPlugins);
        }

        if (fileName.contains('pubspec.yaml') || fileName.contains('pubspec.lock')) {
          final content = file.content as List<int>;
          final pubspecContent = String.fromCharCodes(content);
          final detectedPlugins = _extractPluginsFromPubspec(pubspecContent);
          plugins.addAll(detectedPlugins);
        }
      }

      final totalSize = assetsSize + binariesSize + (apkInfo.fileSize ?? 0);

      return AnalysisResult(
        apkInfo: apkInfo,
        plugins: plugins,
        assets: assets,
        binaries: binaries,
        recommendations: [],
        totalSize: totalSize,
        assetsSize: assetsSize,
        binariesSize: binariesSize,
        analyzedAt: DateTime.now(),
      );
    } catch (e) {
      return null;
    }
  }

  String? _getAssetType(String fileName) {
    if (fileName.endsWith('.png') || fileName.endsWith('.jpg') || fileName.endsWith('.jpeg')) {
      return 'image';
    }
    if (fileName.endsWith('.json')) {
      return 'json';
    }
    if (fileName.endsWith('.ttf') || fileName.endsWith('.otf')) {
      return 'font';
    }
    return 'other';
  }

  String? _extractArchitecture(String fileName) {
    if (fileName.contains('armeabi-v7a')) return 'armeabi-v7a';
    if (fileName.contains('arm64-v8a')) return 'arm64-v8a';
    if (fileName.contains('x86')) return 'x86';
    if (fileName.contains('x86_64')) return 'x86_64';
    return null;
  }

  List<PluginInfo> _extractPluginsFromManifest(String manifestContent) {
    final plugins = <PluginInfo>[];
    try {
      final document = xml.XmlDocument.parse(manifestContent);
      final metaDataNodes = document.findAllElements('meta-data');

      for (final node in metaDataNodes) {
        final name = node.getAttribute('android:name');
        if (name != null && name.contains('flutter.plugins')) {
          final value = node.getAttribute('android:value');
          if (value != null) {
            final pluginNames = value.split(',');
            for (final pluginName in pluginNames) {
              plugins.add(PluginInfo(
                name: pluginName.trim(),
                isPerformanceCritical: _isPerformanceCriticalPlugin(pluginName.trim()),
              ));
            }
          }
        }
      }
    } catch (e) {
    }
    return plugins;
  }

  List<PluginInfo> _extractPluginsFromPubspec(String pubspecContent) {
    final plugins = <PluginInfo>[];
    try {
      final lines = pubspecContent.split('\n');
      bool inDependencies = false;

      for (final line in lines) {
        if (line.trim().startsWith('dependencies:')) {
          inDependencies = true;
          continue;
        }
        if (line.trim().startsWith('dev_dependencies:') || line.trim().isEmpty && inDependencies) {
          inDependencies = false;
        }

        if (inDependencies && line.contains(':')) {
          final parts = line.split(':');
          if (parts.length >= 2) {
            final pluginName = parts[0].trim();
            if (pluginName.isNotEmpty && !pluginName.startsWith('#') && pluginName != 'flutter') {
              plugins.add(PluginInfo(
                name: pluginName,
                version: parts[1].trim(),
                isPerformanceCritical: _isPerformanceCriticalPlugin(pluginName),
              ));
            }
          }
        }
      }
    } catch (e) {
    }
    return plugins;
  }

  bool _isPerformanceCriticalPlugin(String pluginName) {
    const criticalPlugins = [
      'camera',
      'video_player',
      'image_picker',
      'firebase',
      'google_maps',
      'location',
      'bluetooth',
    ];
    return criticalPlugins.any((critical) => pluginName.toLowerCase().contains(critical));
  }
}

