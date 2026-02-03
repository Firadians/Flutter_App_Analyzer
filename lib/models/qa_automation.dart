import 'dart:typed_data';

class ScreenshotEvent {
  final String id;
  final DateTime timestamp;
  final String trigger;
  final String? networkRequestId;
  final String? errorMessage;
  final Uint8List? screenshotBytes;
  final String? filePath;
  final Map<String, dynamic>? context;

  ScreenshotEvent({
    required this.id,
    required this.timestamp,
    required this.trigger,
    this.networkRequestId,
    this.errorMessage,
    this.screenshotBytes,
    this.filePath,
    this.context,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'trigger': trigger,
        'networkRequestId': networkRequestId,
        'errorMessage': errorMessage,
        'filePath': filePath,
        'context': context,
      };

  factory ScreenshotEvent.fromJson(Map<String, dynamic> json) =>
      ScreenshotEvent(
        id: json['id'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        trigger: json['trigger'] as String,
        networkRequestId: json['networkRequestId'] as String?,
        errorMessage: json['errorMessage'] as String?,
        filePath: json['filePath'] as String?,
        context: json['context'] as Map<String, dynamic>?,
      );
}

class MockRule {
  final String id;
  final String name;
  final String pattern;
  final String method;
  final int? statusCode;
  final String? responseBody;
  final Map<String, String>? responseHeaders;
  final int? delayMs;
  final bool isEnabled;
  final Map<String, dynamic>? conditions;

  MockRule({
    required this.id,
    required this.name,
    required this.pattern,
    required this.method,
    this.statusCode,
    this.responseBody,
    this.responseHeaders,
    this.delayMs,
    this.isEnabled = true,
    this.conditions,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'pattern': pattern,
        'method': method,
        'statusCode': statusCode,
        'responseBody': responseBody,
        'responseHeaders': responseHeaders,
        'delayMs': delayMs,
        'isEnabled': isEnabled,
        'conditions': conditions,
      };

  factory MockRule.fromJson(Map<String, dynamic> json) => MockRule(
        id: json['id'] as String,
        name: json['name'] as String,
        pattern: json['pattern'] as String,
        method: json['method'] as String,
        statusCode: json['statusCode'] as int?,
        responseBody: json['responseBody'] as String?,
        responseHeaders: json['responseHeaders'] != null
            ? Map<String, String>.from(json['responseHeaders'] as Map)
            : null,
        delayMs: json['delayMs'] as int?,
        isEnabled: json['isEnabled'] as bool? ?? true,
        conditions: json['conditions'] as Map<String, dynamic>?,
      );
}

class NetworkRule {
  final String id;
  final String name;
  final String type;
  final String condition;
  final String action;
  final bool isEnabled;
  final Map<String, dynamic>? parameters;

  NetworkRule({
    required this.id,
    required this.name,
    required this.type,
    required this.condition,
    required this.action,
    this.isEnabled = true,
    this.parameters,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'condition': condition,
        'action': action,
        'isEnabled': isEnabled,
        'parameters': parameters,
      };

  factory NetworkRule.fromJson(Map<String, dynamic> json) => NetworkRule(
        id: json['id'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        condition: json['condition'] as String,
        action: json['action'] as String,
        isEnabled: json['isEnabled'] as bool? ?? true,
        parameters: json['parameters'] as Map<String, dynamic>?,
      );
}

