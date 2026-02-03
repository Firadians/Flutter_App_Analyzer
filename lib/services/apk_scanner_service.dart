import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_analyzer/models/apk_info.dart';

class ApkScannerService {
  static const MethodChannel _channel = MethodChannel('flutter_analyzer/apk_scanner');


  Future<List<ApkInfo>> scanInstalledApps() async {
    try {
      if (Platform.isAndroid) {
        final result = await _channel.invokeMethod<List>('getInstalledApps');
        if (result == null) return [];

        final apps = <ApkInfo>[];
        for (var i = 0; i < result.length; i++) {
          apps.add(ApkInfo.fromJson(Map<String, dynamic>.from(result[i])));
          if (i % 10 == 0) {
            await Future.delayed(const Duration(milliseconds: 1));
          }
        }
        return apps;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<ApkInfo>> scanFlutterApps() async {
    final allApps = await scanInstalledApps();
    return allApps.where((app) => app.isFlutterApp).toList();
  }

  Future<ApkInfo?> scanApkFile(String filePath) async {
    try {
      if (Platform.isAndroid) {
        final result = await _channel.invokeMethod<Map>('analyzeApkFile', {
          'filePath': filePath,
        });
        if (result == null) return null;
        return ApkInfo.fromJson(Map<String, dynamic>.from(result));
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

