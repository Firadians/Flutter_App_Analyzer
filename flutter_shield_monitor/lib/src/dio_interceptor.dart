import 'package:dio/dio.dart';
import 'package:flutter_shield_monitor/src/flutter_shield_monitor.dart';

class FlutterShieldMonitorInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['_start_time'] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _sendToFlutterShield(
      method: response.requestOptions.method,
      url: response.requestOptions.uri.toString(),
      headers: response.requestOptions.headers.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
      body: response.requestOptions.data?.toString(),
      statusCode: response.statusCode,
      responseBody: response.data?.toString(),
      responseHeaders: response.headers.map.map(
        (key, value) => MapEntry(key, value.join(', ')),
      ),
      startTime: response.requestOptions.extra['_start_time'] as int?,
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _sendToFlutterShield(
      method: err.requestOptions.method,
      url: err.requestOptions.uri.toString(),
      headers: err.requestOptions.headers.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
      body: err.requestOptions.data?.toString(),
      statusCode: err.response?.statusCode,
      responseBody: err.response?.data?.toString(),
      responseHeaders: err.response?.headers.map.map(
        (key, value) => MapEntry(key, value.join(', ')),
      ),
      startTime: err.requestOptions.extra['_start_time'] as int?,
    );
    handler.next(err);
  }

  void _sendToFlutterShield({
    required String method,
    required String url,
    Map<String, String>? headers,
    String? body,
    int? statusCode,
    String? responseBody,
    Map<String, String>? responseHeaders,
    int? startTime,
  }) {
    final duration = startTime != null
        ? DateTime.now().millisecondsSinceEpoch - startTime
        : 0;

    FlutterShieldMonitor.sendNetworkRequest(
      method: method,
      url: url,
      headers: headers,
      body: body,
      statusCode: statusCode,
      responseBody: responseBody,
      responseHeaders: responseHeaders,
      duration: duration,
    );
  }
}

