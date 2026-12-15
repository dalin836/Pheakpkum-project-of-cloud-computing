import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'auth_interceptor.dart';

class ApiClient {
  ApiClient({http.Client? client, AuthInterceptor? interceptor})
    : _client = client ?? http.Client(),
      _interceptor = interceptor ?? AuthInterceptor();

  final http.Client _client;
  final AuthInterceptor _interceptor;

  AuthInterceptor get interceptor => _interceptor;

  String get baseUrl => ApiConfig.baseUrl;

  Future<http.Response> get(
    String path, {
    Map<String, String>? headers,
    bool requireAuth = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final allHeaders = await _buildHeaders(
      headers: headers,
      requireAuth: requireAuth,
    );
    return _client
        .get(uri, headers: allHeaders)
        .timeout(const Duration(seconds: 15));
  }

  Future<http.Response> post(
    String path, {
    Map<String, String>? headers,
    dynamic body,
    bool requireAuth = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final allHeaders = await _buildHeaders(
      headers: headers,
      requireAuth: requireAuth,
    );
    return _client
        .post(uri, headers: allHeaders, body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
  }

  Future<http.Response> put(
    String path, {
    Map<String, String>? headers,
    dynamic body,
    bool requireAuth = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final allHeaders = await _buildHeaders(
      headers: headers,
      requireAuth: requireAuth,
    );
    return _client
        .put(uri, headers: allHeaders, body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
  }

  Future<http.Response> delete(
    String path, {
    Map<String, String>? headers,
    bool requireAuth = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final allHeaders = await _buildHeaders(
      headers: headers,
      requireAuth: requireAuth,
    );
    return _client
        .delete(uri, headers: allHeaders)
        .timeout(const Duration(seconds: 15));
  }

  Future<Map<String, String>> _buildHeaders({
    Map<String, String>? headers,
    bool requireAuth = false,
  }) async {
    final result = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?headers,
    };

    if (requireAuth) {
      final token = await _interceptor.getToken();
      if (token != null) {
        result['Authorization'] = 'Bearer $token';
      }
    }

    return result;
  }

  void close() => _client.close();
}
