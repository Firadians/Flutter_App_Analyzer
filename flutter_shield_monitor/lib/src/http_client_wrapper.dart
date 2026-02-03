import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter_shield_monitor/src/flutter_shield_monitor.dart';

class FlutterShieldHttpClient extends http.BaseClient {
  final http.Client _inner;

  FlutterShieldHttpClient(this._inner);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final startTime = DateTime.now().millisecondsSinceEpoch;
    
    try {
      final response = await _inner.send(request);
      
      final duration = DateTime.now().millisecondsSinceEpoch - startTime;
      
      final responseBody = await response.stream.bytesToString();
      
      FlutterShieldMonitor.sendNetworkRequest(
        method: request.method,
        url: request.url.toString(),
        headers: request.headers,
        body: request is http.Request ? request.body : null,
        statusCode: response.statusCode,
        responseBody: responseBody,
        responseHeaders: response.headers,
        duration: duration,
      );
      
      return http.StreamedResponse(
        Stream.value(responseBody.codeUnits),
        response.statusCode,
        contentLength: responseBody.length,
        request: request,
        headers: response.headers,
        reasonPhrase: response.reasonPhrase,
      );
    } catch (e) {
      final duration = DateTime.now().millisecondsSinceEpoch - startTime;
      
      FlutterShieldMonitor.sendNetworkRequest(
        method: request.method,
        url: request.url.toString(),
        headers: request.headers,
        body: request is http.Request ? request.body : null,
        statusCode: null,
        responseBody: e.toString(),
        responseHeaders: null,
        duration: duration,
      );
      
      rethrow;
    }
  }
}

