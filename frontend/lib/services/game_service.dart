import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/network/auth_interceptor.dart';
import '../models/game_models.dart';

class GameService {
  GameService({http.Client? client, AuthInterceptor? interceptor})
    : _apiClient = ApiClient(client: client, interceptor: interceptor);

  final ApiClient _apiClient;

  Future<List<GameLevelDetail>> getLevels() async {
    final response = await _apiClient.get('/levels');

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load levels (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('Levels endpoint must return a JSON list');
    }

    return decoded
        .map(
          (item) =>
              GameLevelDetail.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<GameLevelDetail> getLevelDetail(int levelId) async {
    final response = await _apiClient.get('/levels/$levelId');

    if (response.statusCode == 404) {
      throw const FormatException('Level not found');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load level detail (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid level detail format');
    }

    return GameLevelDetail.fromJson(decoded);
  }

  Future<Map<String, dynamic>> getWords() async {
    final response = await _apiClient.get('/levels/words');

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load words (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('Words endpoint must return a JSON list');
    }

    return {'words': decoded};
  }

  Future<Map<String, dynamic>> submitResult(GameResult result) async {
    final response = await _apiClient.post(
      '/game/results',
      body: result.toJson(),
      requireAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid submit result response');
      }
      return decoded;
    } else if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    } else {
      throw http.ClientException(
        'Unable to submit result (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }
  }

  Future<UserStats> getUserStats() async {
    final response = await _apiClient.get('/users/stats', requireAuth: true);

    if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load user stats (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid user stats format');
    }

    return UserStats.fromJson(decoded);
  }

  Future<List<LeaderboardEntry>> getLeaderboard({int limit = 50}) async {
    final response = await _apiClient.get('/leaderboard?limit=$limit');

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load leaderboard (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException(
        'Leaderboard endpoint must return a JSON list',
      );
    }

    return decoded
        .map(
          (item) =>
              LeaderboardEntry.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    final response = await _apiClient.get('/users/me', requireAuth: true);

    if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load user profile (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid user profile format');
    }

    return decoded;
  }

  Future<Map<String, dynamic>> updateUserProfile({
    String? fullName,
    String? email,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName;
    if (email != null) body['email'] = email;

    final response = await _apiClient.put(
      '/users/me',
      body: body,
      requireAuth: true,
    );

    if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to update profile (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid update profile response');
    }

    return decoded;
  }

  void close() => _apiClient.close();
}

class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}
