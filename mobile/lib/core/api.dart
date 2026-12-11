import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);
  @override
  String toString() => message;
}

class Api {
  Api._();
  static final Api instance = Api._();

  static const _override = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://127.0.0.1:4100';
    if (Platform.isAndroid) return 'http://10.0.2.2:4100';
    return 'http://127.0.0.1:4100';
  }

  String? token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _send(String method, String path, {Map<String, dynamic>? body, Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl/api$path').replace(queryParameters: query);
    late http.Response res;
    try {
      final request = http.Request(method, uri)..headers.addAll(_headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await request.send().timeout(const Duration(seconds: 25));
      res = await http.Response.fromStream(streamed);
    } catch (e) {
      throw ApiException('Cannot reach the server. Check your connection.', 0);
    }

    dynamic data;
    try {
      data = res.body.isEmpty ? {} : jsonDecode(res.body);
    } catch (_) {
      data = {};
    }
    if (res.statusCode >= 400) {
      throw ApiException(
        (data is Map && data['error'] is String) ? data['error'] as String : 'Request failed (${res.statusCode})',
        res.statusCode,
      );
    }
    return data;
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) => _send('POST', path, body: body);
  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) => _send('PATCH', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);
}
