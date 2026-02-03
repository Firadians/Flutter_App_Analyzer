import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_analyzer/models/network_request.dart';
import 'package:flutter_analyzer/models/apk_info.dart';

class SecurityAnalyzerService {
  List<SecurityRisk> analyzeNetworkRequest(NetworkRequest request) {
    final risks = <SecurityRisk>[];

    if (request.url.startsWith('http://')) {
      risks.add(SecurityRisk(
        type: 'plaintext_http',
        severity: 'high',
        description: 'API call uses unencrypted HTTP connection',
        recommendation: 'Use HTTPS for all API communications',
      ));
    }

    if (request.headers != null) {
      final headers = request.headers!;
      
      if (headers.containsKey('Authorization')) {
        final auth = headers['Authorization']!;
        if (auth.contains('Bearer') && auth.length < 50) {
          risks.add(SecurityRisk(
            type: 'weak_token',
            severity: 'medium',
            description: 'Authorization token appears to be weak or short',
            recommendation: 'Use strong, properly formatted JWT tokens',
          ));
        }
      }

      if (headers.containsKey('X-API-Key') || headers.containsKey('api-key')) {
        risks.add(SecurityRisk(
          type: 'api_key_in_header',
          severity: 'high',
          description: 'API key detected in request headers',
          recommendation: 'Use secure token storage and avoid exposing API keys',
        ));
      }
    }

    if (request.url.contains('api_key=') || request.url.contains('apikey=')) {
      risks.add(SecurityRisk(
        type: 'api_key_in_url',
        severity: 'critical',
        description: 'API key found in URL query parameters',
        recommendation: 'Never include API keys in URLs. Use headers or secure storage',
      ));
    }

    if (request.body != null) {
      final body = request.body!.toLowerCase();
      if (_containsSensitiveData(body)) {
        risks.add(SecurityRisk(
          type: 'sensitive_data_in_body',
          severity: 'high',
          description: 'Sensitive data detected in request body',
          recommendation: 'Encrypt sensitive data before transmission',
        ));
      }
    }

    if (request.responseBody != null) {
      final response = request.responseBody!.toLowerCase();
      if (_containsSensitiveData(response)) {
        risks.add(SecurityRisk(
          type: 'sensitive_data_in_response',
          severity: 'high',
          description: 'Sensitive data detected in API response',
          recommendation: 'Sanitize responses and avoid returning sensitive data',
        ));
      }
    }

    if (request.responseHeaders != null) {
      final headers = request.responseHeaders!;
      
      if (!headers.containsKey('strict-transport-security')) {
        risks.add(SecurityRisk(
          type: 'missing_hsts',
          severity: 'medium',
          description: 'Response missing HSTS header',
          recommendation: 'Enable HSTS to prevent protocol downgrade attacks',
        ));
      }

      if (headers.containsKey('access-control-allow-origin') &&
          headers['access-control-allow-origin'] == '*') {
        risks.add(SecurityRisk(
          type: 'permissive_cors',
          severity: 'medium',
          description: 'CORS policy allows all origins',
          recommendation: 'Restrict CORS to specific trusted origins',
        ));
      }
    }

    return risks;
  }

  bool _containsSensitiveData(String text) {
    final patterns = [
      RegExp(r'\b\d{3}-\d{2}-\d{4}\b'),
      RegExp(r'\b\d{16}\b'),
      RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b'),
      RegExp(r'\b\d{3}-\d{3}-\d{4}\b'),
      RegExp(r'\b\d{10}\b'),
      RegExp(r'password\s*[:=]\s*[^\s]+', caseSensitive: false),
      RegExp(r'secret\s*[:=]\s*[^\s]+', caseSensitive: false),
      RegExp(r'api[_-]?key\s*[:=]\s*[^\s]+', caseSensitive: false),
    ];

    return patterns.any((pattern) => pattern.hasMatch(text));
  }

  SecurityRisk analyzeTlsVersion(String? tlsVersion) {
    if (tlsVersion == null) {
      return SecurityRisk(
        type: 'unknown_tls',
        severity: 'medium',
        description: 'TLS version could not be determined',
        recommendation: 'Ensure TLS 1.2 or higher is used',
      );
    }

    if (tlsVersion.contains('1.0') || tlsVersion.contains('1.1')) {
      return SecurityRisk(
        type: 'weak_tls',
        severity: 'high',
        description: 'Using deprecated TLS version: $tlsVersion',
        recommendation: 'Upgrade to TLS 1.2 or higher',
      );
    }

    if (tlsVersion.contains('1.3')) {
      return SecurityRisk(
        type: 'strong_tls',
        severity: 'low',
        description: 'Using secure TLS 1.3',
        recommendation: null,
      );
    }

    return SecurityRisk(
      type: 'tls_ok',
      severity: 'low',
      description: 'Using acceptable TLS version: $tlsVersion',
      recommendation: null,
    );
  }

  List<SecurityRisk> scanHardcodedSecrets(String code) {
    final risks = <SecurityRisk>[];
    final patterns = {
      'api_key': RegExp(r'api[_-]?key\s*[:=]\s*([^\s]+)', caseSensitive: false),
      'secret': RegExp(r'secret\s*[:=]\s*([^\s]+)', caseSensitive: false),
      'password': RegExp(r'password\s*[:=]\s*([^\s]+)', caseSensitive: false),
      'token': RegExp(r'token\s*[:=]\s*([^\s]+)', caseSensitive: false),
    };

    for (final entry in patterns.entries) {
      if (entry.value.hasMatch(code)) {
        risks.add(SecurityRisk(
          type: 'hardcoded_${entry.key}',
          severity: 'critical',
          description: 'Hardcoded ${entry.key} detected in code',
          recommendation: 'Move secrets to environment variables or secure storage',
        ));
      }
    }

    return risks;
  }

  List<SecurityRisk> analyzeApk(ApkInfo apkInfo) {
    final risks = <SecurityRisk>[];
    
    if (apkInfo.filePath == null) return risks;
    
    try {
      final file = File(apkInfo.filePath!);
      if (!file.existsSync()) return risks;

      final bytes = file.readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);

      String? manifestContent;
      String? pubspecContent;
      final assetFiles = <String>[];

      for (final file in archive) {
        final fileName = file.name;

        if (fileName == 'AndroidManifest.xml') {
          manifestContent = String.fromCharCodes(file.content as List<int>);
        }

        if (fileName.contains('pubspec.yaml') || fileName.contains('pubspec.lock')) {
          pubspecContent = String.fromCharCodes(file.content as List<int>);
        }

        if (fileName.startsWith('assets/')) {
          assetFiles.add(fileName);
          final content = String.fromCharCodes(file.content as List<int>);
          risks.addAll(scanHardcodedSecrets(content));
        }
      }

      if (manifestContent != null) {
        risks.addAll(_analyzeManifest(manifestContent));
      }

      if (pubspecContent != null) {
        risks.addAll(_analyzePubspec(pubspecContent));
      }

      risks.addAll(_analyzeApkStructure(apkInfo, archive));
    } catch (e) {
      risks.add(SecurityRisk(
        type: 'analysis_error',
        severity: 'medium',
        description: 'Failed to analyze APK: ${e.toString()}',
        recommendation: 'Ensure APK file is accessible and valid',
      ));
    }

    return risks;
  }

  List<SecurityRisk> _analyzeManifest(String manifestContent) {
    final risks = <SecurityRisk>[];

    if (manifestContent.contains('android:debuggable="true"')) {
      risks.add(SecurityRisk(
        type: 'debuggable_release',
        severity: 'critical',
        description: 'App is debuggable in release build',
        recommendation: 'Set android:debuggable="false" in release builds',
      ));
    }

    if (manifestContent.contains('android:usesCleartextTraffic="true"')) {
      risks.add(SecurityRisk(
        type: 'cleartext_traffic',
        severity: 'high',
        description: 'App allows cleartext (HTTP) traffic',
        recommendation: 'Set android:usesCleartextTraffic="false" and use HTTPS only',
      ));
    }

    if (manifestContent.contains('android:allowBackup="true"')) {
      risks.add(SecurityRisk(
        type: 'backup_enabled',
        severity: 'medium',
        description: 'App allows backup which may expose sensitive data',
        recommendation: 'Set android:allowBackup="false" or implement custom backup rules',
      ));
    }

    final dangerousPermissions = [
      'READ_SMS',
      'SEND_SMS',
      'READ_PHONE_STATE',
      'READ_CONTACTS',
      'WRITE_CONTACTS',
      'READ_CALENDAR',
      'WRITE_CALENDAR',
      'ACCESS_FINE_LOCATION',
      'ACCESS_COARSE_LOCATION',
      'RECORD_AUDIO',
      'CAMERA',
    ];

    for (final permission in dangerousPermissions) {
      if (manifestContent.contains(permission)) {
        risks.add(SecurityRisk(
          type: 'dangerous_permission',
          severity: 'medium',
          description: 'App requests dangerous permission: $permission',
          recommendation: 'Ensure permission is necessary and request at runtime',
        ));
      }
    }

    if (!manifestContent.contains('android:networkSecurityConfig')) {
      risks.add(SecurityRisk(
        type: 'no_network_security_config',
        severity: 'medium',
        description: 'No network security configuration found',
        recommendation: 'Implement network security config to enforce HTTPS and certificate pinning',
      ));
    }

    return risks;
  }

  List<SecurityRisk> _analyzePubspec(String pubspecContent) {
    final risks = <SecurityRisk>[];

    final vulnerablePackages = [
      'http:',
      'dio:',
      'flutter_secure_storage:',
    ];

    for (final package in vulnerablePackages) {
      if (pubspecContent.contains(package)) {
        final versionMatch = RegExp(r'$package\s*([^\s]+)').firstMatch(pubspecContent);
        if (versionMatch != null) {
          final version = versionMatch.group(1);
          if (version != null && !version.contains('^') && !version.contains('>=')) {
            risks.add(SecurityRisk(
              type: 'pinned_dependency',
              severity: 'low',
              description: 'Package $package uses pinned version which may miss security updates',
              recommendation: 'Use version ranges (^) to allow security patches',
            ));
          }
        }
      }
    }

    if (pubspecContent.contains('flutter_secure_storage') && 
        !pubspecContent.contains('encrypted_shared_preferences')) {
      risks.add(SecurityRisk(
        type: 'insecure_storage',
        severity: 'medium',
        description: 'App may be using insecure storage methods',
        recommendation: 'Use flutter_secure_storage for sensitive data',
      ));
    }

    return risks;
  }

  List<SecurityRisk> _analyzeApkStructure(ApkInfo apkInfo, Archive archive) {
    final risks = <SecurityRisk>[];

    bool hasNativeLibs = false;
    bool hasJniLibs = false;

    for (final file in archive) {
      if (file.name.startsWith('lib/') && file.name.endsWith('.so')) {
        hasNativeLibs = true;
        if (file.name.contains('jni')) {
          hasJniLibs = true;
        }
      }
    }

    if (hasNativeLibs && !hasJniLibs) {
      risks.add(SecurityRisk(
        type: 'native_libraries',
        severity: 'low',
        description: 'App contains native libraries which may have security vulnerabilities',
        recommendation: 'Regularly update native libraries and scan for known CVEs',
      ));
    }

    if (apkInfo.fileSize != null && apkInfo.fileSize! > 100 * 1024 * 1024) {
      risks.add(SecurityRisk(
        type: 'large_apk_size',
        severity: 'low',
        description: 'APK size is very large (${(apkInfo.fileSize! / 1024 / 1024).toStringAsFixed(1)}MB)',
        recommendation: 'Consider using App Bundle and reducing asset sizes',
      ));
    }

    return risks;
  }
}

