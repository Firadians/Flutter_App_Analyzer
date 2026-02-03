class NetworkRequest {
  final String id;
  final String method;
  final String url;
  final Map<String, String>? headers;
  final String? body;
  final int? statusCode;
  final String? responseBody;
  final Map<String, String>? responseHeaders;
  final int duration;
  final DateTime timestamp;
  final String? widgetContext;
  final String? stackTrace;
  final bool isMocked;
  final SecurityRisk? securityRisk;
  final String? packageName;
  final String? appName;

  NetworkRequest({
    required this.id,
    required this.method,
    required this.url,
    this.headers,
    this.body,
    this.statusCode,
    this.responseBody,
    this.responseHeaders,
    required this.duration,
    required this.timestamp,
    this.widgetContext,
    this.stackTrace,
    this.isMocked = false,
    this.securityRisk,
    this.packageName,
    this.appName,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'method': method,
        'url': url,
        'headers': headers,
        'body': body,
        'statusCode': statusCode,
        'responseBody': responseBody,
        'responseHeaders': responseHeaders,
        'duration': duration,
        'timestamp': timestamp.toIso8601String(),
        'widgetContext': widgetContext,
        'stackTrace': stackTrace,
        'isMocked': isMocked,
        'securityRisk': securityRisk?.toJson(),
        'packageName': packageName,
        'appName': appName,
      };

  factory NetworkRequest.fromJson(Map<String, dynamic> json) => NetworkRequest(
        id: json['id'] as String,
        method: json['method'] as String,
        url: json['url'] as String,
        headers: json['headers'] != null
            ? Map<String, String>.from(json['headers'] as Map)
            : null,
        body: json['body'] as String?,
        statusCode: json['statusCode'] as int?,
        responseBody: json['responseBody'] as String?,
        responseHeaders: json['responseHeaders'] != null
            ? Map<String, String>.from(json['responseHeaders'] as Map)
            : null,
        duration: json['duration'] as int,
        timestamp: DateTime.parse(json['timestamp'] as String),
        widgetContext: json['widgetContext'] as String?,
        stackTrace: json['stackTrace'] as String?,
        isMocked: json['isMocked'] as bool? ?? false,
        securityRisk: json['securityRisk'] != null
            ? SecurityRisk.fromJson(json['securityRisk'] as Map<String, dynamic>)
            : null,
        packageName: json['packageName'] as String?,
        appName: json['appName'] as String?,
      );
}

class SecurityRisk {
  final String type;
  final String severity;
  final String description;
  final String? recommendation;
  final Map<String, dynamic>? details;

  SecurityRisk({
    required this.type,
    required this.severity,
    required this.description,
    this.recommendation,
    this.details,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'severity': severity,
        'description': description,
        'recommendation': recommendation,
        'details': details,
      };

  factory SecurityRisk.fromJson(Map<String, dynamic> json) => SecurityRisk(
        type: json['type'] as String,
        severity: json['severity'] as String,
        description: json['description'] as String,
        recommendation: json['recommendation'] as String?,
        details: json['details'] as Map<String, dynamic>?,
      );
}

class WidgetApiCorrelation {
  final String widgetName;
  final String apiUrl;
  final int callCount;
  final int averageLatency;
  final DateTime firstCall;
  final DateTime lastCall;
  final List<String> stackTraces;

  WidgetApiCorrelation({
    required this.widgetName,
    required this.apiUrl,
    required this.callCount,
    required this.averageLatency,
    required this.firstCall,
    required this.lastCall,
    required this.stackTraces,
  });

  Map<String, dynamic> toJson() => {
        'widgetName': widgetName,
        'apiUrl': apiUrl,
        'callCount': callCount,
        'averageLatency': averageLatency,
        'firstCall': firstCall.toIso8601String(),
        'lastCall': lastCall.toIso8601String(),
        'stackTraces': stackTraces,
      };

  factory WidgetApiCorrelation.fromJson(Map<String, dynamic> json) =>
      WidgetApiCorrelation(
        widgetName: json['widgetName'] as String,
        apiUrl: json['apiUrl'] as String,
        callCount: json['callCount'] as int,
        averageLatency: json['averageLatency'] as int,
        firstCall: DateTime.parse(json['firstCall'] as String),
        lastCall: DateTime.parse(json['lastCall'] as String),
        stackTraces: List<String>.from(json['stackTraces'] as List),
      );
}

