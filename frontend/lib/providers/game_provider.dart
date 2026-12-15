import 'dart:async';

import 'package:flutter/foundation.dart';

import '../features/levels/domain/game_level.dart';
import '../models/game_models.dart';
import '../services/game_service.dart';

class GameProvider extends ChangeNotifier {
  GameProvider({GameService? gameService})
    : _gameService = gameService ?? GameService();

  final GameService _gameService;

  bool _isLoading = false;
  String? _error;
  List<GameLevel> _levels = [];
  GameLevelDetail? _currentLevel;
  List<TilePiece> _tiles = [];
  Timer? _timer;
  int _timeRemaining = 0;
  int _score = 0;
  int _wordsMatched = 0;
  TilePiece? _firstSelected;
  bool _isGameActive = false;
  bool _isGameCompleted = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<GameLevel> get levels => _levels;
  GameLevelDetail? get currentLevel => _currentLevel;
  List<TilePiece> get tiles => _tiles;
  int get timeRemaining => _timeRemaining;
  int get score => _score;
  int get wordsMatched => _wordsMatched;
  int get totalWords => (_currentLevel?.pieceCount ?? 0) ~/ 2;
  TilePiece? get firstSelected => _firstSelected;
  bool get isGameActive => _isGameActive;
  bool get isGameCompleted => _isGameCompleted;
  bool get hasSecondSelected => _firstSelected != null;
  int get targetScore => _currentLevel?.targetScore ?? 0;
  bool get isTargetReached => _score >= targetScore;

  Future<void> loadLevels() async {
    _setLoading(true);
    _setError(null);

    try {
      _levels = await _gameService.getLevels();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> startLevel(int levelId) async {
    _setLoading(true);
    _setError(null);

    try {
      final detail = await _gameService.getLevelDetail(levelId);
      _currentLevel = detail;
      _tiles = List<TilePiece>.from(detail.tiles);
      _timeRemaining = detail.timeLimitSeconds;
      _score = 0;
      _wordsMatched = 0;
      _firstSelected = null;
      _isGameActive = true;
      _isGameCompleted = false;
      _startTimer();
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_timeRemaining > 0 && _isGameActive) {
        _timeRemaining--;
        if (_timeRemaining == 0) {
          endGame();
        }
        notifyListeners();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
  }

  void selectTile(int index) {
    if (!_isGameActive || _isGameCompleted) return;

    final tile = _tiles[index];
    if (tile.isMatched || tile.isSelected) return;

    if (_firstSelected == null) {
      _tiles[index] = tile.copyWith(isSelected: true, isRevealed: true);
      _firstSelected = _tiles[index];
      notifyListeners();
    } else {
      _tiles[index] = tile.copyWith(isSelected: true, isRevealed: true);
      final second = _tiles[index];
      _checkMatch(_firstSelected!, second);
    }
  }

  void _checkMatch(TilePiece first, TilePiece second) {
    final isMatch = first.pairKey == second.pairKey && first.id != second.id;

    if (isMatch) {
      final firstIndex = _tiles.indexWhere((t) => t.id == first.id);
      final secondIndex = _tiles.indexWhere((t) => t.id == second.id);
      if (firstIndex != -1) {
        _tiles[firstIndex] = _tiles[firstIndex].copyWith(
          isMatched: true,
          isSelected: false,
        );
      }
      if (secondIndex != -1) {
        _tiles[secondIndex] = _tiles[secondIndex].copyWith(
          isMatched: true,
          isSelected: false,
        );
      }
      _wordsMatched++;
      _score += 100;

      if (_wordsMatched >= totalWords) {
        endGame(completed: true);
      }
    } else {
      final firstIndex = _tiles.indexWhere((t) => t.id == first.id);
      final secondIndex = _tiles.indexWhere((t) => t.id == second.id);
      Future.delayed(const Duration(milliseconds: 800), () {
        if (firstIndex != -1) {
          _tiles[firstIndex] = _tiles[firstIndex].copyWith(
            isSelected: false,
            isRevealed: false,
          );
        }
        if (secondIndex != -1) {
          _tiles[secondIndex] = _tiles[secondIndex].copyWith(
            isSelected: false,
            isRevealed: false,
          );
        }
        _firstSelected = null;
        notifyListeners();
      });
    }

    _firstSelected = null;
    notifyListeners();
  }

  void endGame({bool completed = false}) {
    _stopTimer();
    _isGameActive = false;
    _isGameCompleted = completed;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> submitResult() async {
    if (_currentLevel == null) return null;

    final result = GameResult(
      levelId: _currentLevel!.id,
      score: _score,
      timeSpentSeconds: (_currentLevel!.timeLimitSeconds - _timeRemaining)
          .clamp(0, _currentLevel!.timeLimitSeconds),
      wordsMatched: _wordsMatched,
      totalWords: totalWords,
      isCompleted: _isGameCompleted,
      isTargetReached: isTargetReached,
      starsEarned: _calculateStars(),
      xpEarned: _calculateXP(),
    );

    try {
      final response = await _gameService.submitResult(result);
      return response;
    } catch (e) {
      _setError(e.toString());
      return null;
    }
  }

  int _calculateStars() {
    if (_wordsMatched == 0) return 0;
    final percentage = _wordsMatched / totalWords;
    if (percentage >= 0.9) return 3;
    if (percentage >= 0.7) return 2;
    if (percentage >= 0.5) return 1;
    return 0;
  }

  int _calculateXP() {
    return (_score ~/ 10) + (_wordsMatched * 5);
  }

  void restartLevel() {
    if (_currentLevel == null) return;
    _tiles = List<TilePiece>.from(
      _currentLevel!.tiles.map(
        (t) =>
            t.copyWith(isMatched: false, isSelected: false, isRevealed: false),
      ),
    );
    _timeRemaining = _currentLevel!.timeLimitSeconds;
    _score = 0;
    _wordsMatched = 0;
    _firstSelected = null;
    _isGameActive = true;
    _isGameCompleted = false;
    _startTimer();
    notifyListeners();
  }

  void pauseGame() {
    _isGameActive = false;
    _stopTimer();
    notifyListeners();
  }

  void resumeGame() {
    _isGameActive = true;
    _startTimer();
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopTimer();
    _gameService.close();
    super.dispose();
  }
}
