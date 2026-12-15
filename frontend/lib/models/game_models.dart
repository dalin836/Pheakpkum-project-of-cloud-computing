import 'package:frontend/features/levels/domain/game_level.dart';

class GameLevelDetail extends GameLevel {
  const GameLevelDetail({
    required super.id,
    required super.title,
    required super.difficulty,
    required super.pieceCount,
    required super.timeLimitSeconds,
    required super.gridColumns,
    required super.maxAddRows,
    required super.targetScore,
    required super.tiles,
  });

  factory GameLevelDetail.fromJson(Map<String, dynamic> json) {
    return GameLevelDetail(
      id: json['id'] as int,
      title: json['title'] as String,
      difficulty: json['difficulty'] as String,
      pieceCount: json['piece_count'] as int,
      timeLimitSeconds: json['time_limit_seconds'] as int,
      gridColumns: json['grid_columns'] as int,
      maxAddRows: json['max_add_rows'] as int,
      targetScore: json['target_score'] as int,
      tiles: (json['tiles'] as List? ?? [])
          .map(
            (item) =>
                TilePiece.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }
}

class GameResult {
  GameResult({
    required this.levelId,
    required this.score,
    required this.timeSpentSeconds,
    required this.wordsMatched,
    required this.totalWords,
    required this.isCompleted,
    required this.isTargetReached,
    this.starsEarned = 0,
    this.xpEarned = 0,
  });

  final int levelId;
  final int score;
  final int timeSpentSeconds;
  final int wordsMatched;
  final int totalWords;
  final bool isCompleted;
  final bool isTargetReached;
  final int starsEarned;
  final int xpEarned;

  Map<String, dynamic> toJson() {
    return {
      'level_id': levelId,
      'score': score,
      'time_spent_seconds': timeSpentSeconds,
      'words_matched': wordsMatched,
      'total_words': totalWords,
      'is_completed': isCompleted,
      'is_target_reached': isTargetReached,
      'stars_earned': starsEarned,
      'xp_earned': xpEarned,
    };
  }
}

class UserStats {
  UserStats({
    required this.gamesPlayed,
    required this.gamesWon,
    required this.totalScore,
    required this.bestScore,
    required this.averageScore,
    required this.totalXP,
    required this.currentLevel,
    required this.completedLevels,
  });

  final int gamesPlayed;
  final int gamesWon;
  final int totalScore;
  final int bestScore;
  final double averageScore;
  final int totalXP;
  final int currentLevel;
  final List<int> completedLevels;

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      gamesPlayed: json['games_played'] as int? ?? 0,
      gamesWon: json['games_won'] as int? ?? 0,
      totalScore: json['total_score'] as int? ?? 0,
      bestScore: json['best_score'] as int? ?? 0,
      averageScore: (json['average_score'] as num? ?? 0).toDouble(),
      totalXP: json['total_xp'] as int? ?? 0,
      currentLevel: json['current_level'] as int? ?? 1,
      completedLevels: (json['completed_levels'] as List? ?? [])
          .cast<int>()
          .toList(),
    );
  }
}

class LeaderboardEntry {
  LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.score,
    required this.level,
    required this.xp,
    this.avatarUrl,
  });

  final int rank;
  final int userId;
  final String username;
  final int score;
  final int level;
  final int xp;
  final String? avatarUrl;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: json['rank'] as int,
      userId: json['user_id'] as int,
      username: json['username'] as String,
      score: json['score'] as int,
      level: json['level'] as int,
      xp: json['xp'] as int,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}
