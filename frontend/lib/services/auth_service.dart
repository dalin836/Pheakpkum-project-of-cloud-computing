import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/network/auth_interceptor.dart';
import '../models/auth_models.dart';

class AuthService {
  AuthService({http.Client? client, AuthInterceptor? interceptor})
    : _apiClient = ApiClient(client: client, interceptor: interceptor);

  final ApiClient _apiClient;

  Future<AuthResponse> login(String username, String password) async {
    final response = await _apiClient.post(
      '/auth/login',
      body: {'username': username, 'password': password},
    );

    return _handleAuthResponse(response);
  }

  Future<AuthResponse> register({
    required String username,
    required String email,
    required String password,
    String? fullName,
  }) async {
    final body = <String, dynamic>{
      'username': username,
      'email': email,
      'password': password,
    };
    if (fullName != null) {
      body['full_name'] = fullName;
    }

    final response = await _apiClient.post('/auth/register', body: body);

    return _handleAuthResponse(response);
  }

  Future<void> logout() async {
    try {
      await _apiClient.post('/auth/logout', requireAuth: true);
    } catch (_) {
      // Ignore errors during logout
    } finally {
      await _apiClient.interceptor.clear();
    }
  }

  Future<AuthResponse> refreshToken() async {
    final refreshToken = await _apiClient.interceptor.getRefreshToken();
    if (refreshToken == null) {
      throw const FormatException('No refresh token available');
    }

    final response = await _apiClient.post(
      '/auth/refresh',
      body: {'refresh_token': refreshToken},
    );

    return _handleAuthResponse(response);
  }

  Future<bool> isAuthenticated() async {
    return await _apiClient.interceptor.isAuthenticated();
  }

  Future<void> saveSession(AuthResponse authResponse) async {
    await _apiClient.interceptor.saveToken(
      authResponse.accessToken,
      authResponse.refreshToken,
    );
    await _apiClient.interceptor.saveUserProfile(authResponse.user.toJson());
  }

  Future<Map<String, dynamic>?> getStoredUser() async {
    return await _apiClient.interceptor.getUserProfile();
  }

  AuthResponse _handleAuthResponse(http.Response response) {
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid auth response format');
      }
      return AuthResponse.fromJson(decoded);
    } else if (response.statusCode == 400 ||
        response.statusCode == 401 ||
        response.statusCode == 403) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final message = decoded is Map<String, dynamic>
          ? (decoded['detail'] as String? ??
                decoded['message'] as String? ??
                'Authentication failed')
          : 'Authentication failed';
      throw AuthException(message);
    } else {
      throw http.ClientException(
        'Server error (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }
  }

  void close() => _apiClient.close();
}

class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}
