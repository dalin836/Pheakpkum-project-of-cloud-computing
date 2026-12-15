import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/api_config.dart';
import '../domain/game_level.dart';

class LevelApi {
  LevelApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<GameLevel>> fetchLevels() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/levels');
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load levels (HTTP ${response.statusCode}).',
        uri,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException(
        'The levels endpoint must return a JSON list.',
      );
    }

    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('A level entry must be a JSON object.');
          }
          return GameLevel.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<GameLevel> fetchLevelDetail(int levelId) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/levels/$levelId');
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load level $levelId (HTTP ${response.statusCode}).',
        uri,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Level detail must be a JSON object.');
    }
    return GameLevel.fromJson(decoded);
  }

  Future<List<WordEntry>> fetchWords() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/levels/words');
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load Khmer dictionary (HTTP ${response.statusCode}).',
        uri,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException(
        'The words endpoint must return a JSON list.',
      );
    }

    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('A word entry must be a JSON object.');
          }
          return WordEntry.fromJson(item);
        })
        .toList(growable: false);
  }

  void close() => _client.close();
}
