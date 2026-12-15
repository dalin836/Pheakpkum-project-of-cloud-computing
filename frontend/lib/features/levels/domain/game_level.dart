class TilePiece {
  const TilePiece({
    this.id = 0,
    required this.char,
    this.isDependent = false,
    this.wordId = '',
    this.pairKey = '',
    this.isMatched = false,
    this.isSelected = false,
    this.isRevealed = false,
  });

  final int id;
  final String char;
  final bool isDependent;
  final String wordId;
  final String pairKey;
  final bool isMatched;
  final bool isSelected;
  final bool isRevealed;

  TilePiece copyWith({
    int? id,
    String? char,
    bool? isDependent,
    String? wordId,
    String? pairKey,
    bool? isMatched,
    bool? isSelected,
    bool? isRevealed,
  }) {
    return TilePiece(
      id: id ?? this.id,
      char: char ?? this.char,
      isDependent: isDependent ?? this.isDependent,
      wordId: wordId ?? this.wordId,
      pairKey: pairKey ?? this.pairKey,
      isMatched: isMatched ?? this.isMatched,
      isSelected: isSelected ?? this.isSelected,
      isRevealed: isRevealed ?? this.isRevealed,
    );
  }

  factory TilePiece.fromJson(Map<String, dynamic> json) {
    return TilePiece(
      id: json['id'] as int? ?? 0,
      char: json['char'] as String? ?? '',
      isDependent: json['is_dependent'] as bool? ?? false,
      wordId: json['word_id'] as String? ?? '',
      pairKey: json['pair_key'] as String? ?? '',
      isMatched: json['is_matched'] as bool? ?? false,
      isSelected: json['is_selected'] as bool? ?? false,
      isRevealed: json['is_revealed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'char': char,
      'is_dependent': isDependent,
      'word_id': wordId,
      'pair_key': pairKey,
      'is_matched': isMatched,
      'is_selected': isSelected,
      'is_revealed': isRevealed,
    };
  }
}

class WordEntry {
  const WordEntry({
    required this.id,
    required this.word,
    required this.romanization,
    required this.meaningKm,
    required this.meaningEn,
    required this.gradeLevel,
  });

  final String id;
  final String word;
  final String romanization;
  final String meaningKm;
  final String meaningEn;
  final int gradeLevel;

  factory WordEntry.fromJson(Map<String, dynamic> json) {
    return WordEntry(
      id: json['id'] as String? ?? '',
      word: json['word'] as String? ?? '',
      romanization: json['romanization'] as String? ?? '',
      meaningKm: json['meaning_km'] as String? ?? '',
      meaningEn: json['meaning_en'] as String? ?? '',
      gradeLevel: json['grade_level'] as int? ?? 1,
    );
  }
}

class GameLevel {
  const GameLevel({
    required this.id,
    required this.title,
    required this.difficulty,
    required this.pieceCount,
    this.timeLimitSeconds = 60,
    this.gridColumns = 9,
    this.maxAddRows = 1,
    this.targetScore = 600,
    this.tiles = const [],
  });

  final int id;
  final String title;
  final String difficulty;
  final int pieceCount;
  final int timeLimitSeconds;
  final int gridColumns;
  final int maxAddRows;
  final int targetScore;
  final List<TilePiece> tiles;

  factory GameLevel.fromJson(Map<String, dynamic> json) {
    final rawTiles = json['tiles'] as List<dynamic>? ?? const [];
    return GameLevel(
      id: json['id'] as int,
      title: json['title'] as String? ?? 'Level ${json['id']}',
      difficulty: json['difficulty'] as String? ?? 'Easy',
      pieceCount: json['piece_count'] as int? ?? rawTiles.length,
      timeLimitSeconds: json['time_limit_seconds'] as int? ?? 60,
      gridColumns: json['grid_columns'] as int? ?? 9,
      maxAddRows: json['max_add_rows'] as int? ?? 1,
      targetScore: json['target_score'] as int? ?? 600,
      tiles: rawTiles
          .map((e) => TilePiece.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
