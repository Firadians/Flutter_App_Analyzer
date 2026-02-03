import 'dart:typed_data';

class ApkInfo {
  final String packageName;
  final String appName;
  final String version;
  final String? versionCode;
  final String? filePath;
  final int? fileSize;
  final DateTime? installDate;
  final bool isFlutterApp;
  final Uint8List? iconBytes;

  ApkInfo({
    required this.packageName,
    required this.appName,
    required this.version,
    this.versionCode,
    this.filePath,
    this.fileSize,
    this.installDate,
    this.isFlutterApp = false,
    this.iconBytes,
  });

  Map<String, dynamic> toJson() => {
        'packageName': packageName,
        'appName': appName,
        'version': version,
        'versionCode': versionCode,
        'filePath': filePath,
        'fileSize': fileSize,
        'installDate': installDate?.toIso8601String(),
        'isFlutterApp': isFlutterApp,
        'iconBytes': iconBytes != null ? iconBytes!.toList() : null,
      };

  factory ApkInfo.fromJson(Map<String, dynamic> json) {
    Uint8List? iconBytes;
    if (json['iconBytes'] != null) {
      final iconList = json['iconBytes'] as List;
      iconBytes = Uint8List.fromList(iconList.map((e) => e as int).toList());
    }
    
    return ApkInfo(
      packageName: json['packageName'] as String,
      appName: json['appName'] as String,
      version: json['version'] as String,
      versionCode: json['versionCode'] as String?,
      filePath: json['filePath'] as String?,
      fileSize: json['fileSize'] as int?,
      installDate: json['installDate'] != null
          ? DateTime.parse(json['installDate'] as String)
          : null,
      isFlutterApp: json['isFlutterApp'] as bool? ?? false,
      iconBytes: iconBytes,
    );
  }
}

