import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthInterceptor {
  AuthInterceptor({this.storage});

  final FlutterSecureStorage? storage;

  static const _tokenKey = 'auth_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userKey = 'user_profile';

  Future<String?> getToken() async {
    if (storage == null) return null;
    return await storage!.read(key: _tokenKey);
  }

  Future<String?> getRefreshToken() async {
    if (storage == null) return null;
    return await storage!.read(key: _refreshTokenKey);
  }

  Future<void> saveToken(String token, String? refreshToken) async {
    if (storage == null) return;
    await storage!.write(key: _tokenKey, value: token);
    if (refreshToken != null) {
      await storage!.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  Future<void> saveUserProfile(Map<String, dynamic> profile) async {
    if (storage == null) return;
    await storage!.write(key: _userKey, value: jsonEncode(profile));
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    if (storage == null) return null;
    final data = await storage!.read(key: _userKey);
    if (data == null) return null;
    try {
      return _parseUserProfile(data);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _parseUserProfile(String data) {
    final decoded = jsonDecode(data);
    if (decoded is! Map) {
      throw const FormatException('Invalid stored user profile');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<void> clear() async {
    if (storage == null) return;
    await storage!.delete(key: _tokenKey);
    await storage!.delete(key: _refreshTokenKey);
    await storage!.delete(key: _userKey);
  }

  Future<bool> isAuthenticated() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
