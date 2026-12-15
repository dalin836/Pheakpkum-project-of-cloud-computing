import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../levels/data/level_api.dart';
import '../../levels/domain/game_level.dart';
import '../../../core/theme/app_theme.dart';

class _BoardTile {
  _BoardTile({
    required this.char,
    required this.isDependent,
    this.cleared = false,
  });

  final String char;
  final bool isDependent;
  bool cleared;

  _BoardTile copy() =>
      _BoardTile(char: char, isDependent: isDependent, cleared: cleared);
}

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.level,
    this.hasNextLevel = false,
    this.levelApi,
  });

  final GameLevel level;
  final bool hasNextLevel;
  final LevelApi? levelApi;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const String _dottedCircle = '\u25CC'; // ◌
  static const Set<String> _leftVowels = {'េ', 'ែ', 'ៃ', 'ោ', 'ៅ'};

  late final LevelApi _api;
  late final bool _ownsApi;

  Timer? _timer;
  int _secondsRemaining = 90;
  bool _isGameOver = false;

  bool _isLoading = true;
  String? _error;

  late GameLevel _level;
  List<_BoardTile> _tiles = [];
  Map<String, WordEntry> _dictionary = {};

  int? _selectedIndex;
  List<int> _hintIndices = [];
  int _addRowsRemaining = 1;
  int _hintsRemaining = 1;
  int _score = 0;
  WordEntry? _lastMatchedWord;

  @override
  void initState() {
    super.initState();
    _ownsApi = widget.levelApi == null;
    _api = widget.levelApi ?? LevelApi();
    _initGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_ownsApi) {
      _api.close();
    }
    super.dispose();
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    _secondsRemaining = seconds;
    _isGameOver = false;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
          _isGameOver = true;
        });
        _showTimeUpDialog();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  String get _formattedTime {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _initGame() async {
    _timer?.cancel();
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _api.fetchLevelDetail(widget.level.id),
        _api.fetchWords(),
      ]);

      final detail = results[0] as GameLevel;
      final words = results[1] as List<WordEntry>;

      final dictMap = <String, WordEntry>{};
      for (final w in words) {
        dictMap[_cleanKhmer(w.word)] = w;
      }

      if (!mounted) return;
      setState(() {
        _level = detail;
        _dictionary = dictMap;
        _tiles = detail.tiles
            .map((t) => _BoardTile(char: t.char, isDependent: t.isDependent))
            .toList();
        _addRowsRemaining = detail.maxAddRows;
        _hintsRemaining = 1;
        _selectedIndex = null;
        _hintIndices = [];
        _score = 0;
        _lastMatchedWord = null;
        _isLoading = false;
      });

      _startTimer(detail.timeLimitSeconds);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _cleanKhmer(String input) {
    return input.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '').trim();
  }

  String _formatTileLabel(_BoardTile tile) {
    if (!tile.isDependent) return tile.char;
    // Left-side vowels show a tofu box with \u25CC on Windows; \u00A0 renders them cleanly
    if (_leftVowels.contains(tile.char)) {
      return '\u00A0${tile.char}';
    }
    return '$_dottedCircle${tile.char}';
  }

  /// Checks both A+B and B+A against the 60-word Khmer dictionary
  WordEntry? _findMatchedWord(int idxA, int idxB) {
    final forward = _cleanKhmer(_tiles[idxA].char + _tiles[idxB].char);
    if (_dictionary.containsKey(forward)) return _dictionary[forward];

    final reverse = _cleanKhmer(_tiles[idxB].char + _tiles[idxA].char);
    if (_dictionary.containsKey(reverse)) return _dictionary[reverse];

    return null;
  }

  /// True if two tiles form a valid Khmer word OR are identical tiles
  bool _canPair(int idxA, int idxB) {
    if (_findMatchedWord(idxA, idxB) != null) return true;
    return _cleanKhmer(_tiles[idxA].char) == _cleanKhmer(_tiles[idxB].char) &&
        _tiles[idxA].isDependent == _tiles[idxB].isDependent;
  }

  void _onTileTap(int index) {
    if (_isGameOver || _tiles[index].cleared) return;

    setState(() {
      _hintIndices = [];

      if (_selectedIndex == null) {
        _selectedIndex = index;
        return;
      }

      if (_selectedIndex == index) {
        _selectedIndex = null;
        return;
      }

      final idxA = _selectedIndex!;
      final idxB = index;
      _selectedIndex = null;

      if (_canPair(idxA, idxB)) {
        final matchedWord = _findMatchedWord(idxA, idxB);
        _tiles[idxA].cleared = true;
        _tiles[idxB].cleared = true;

        if (matchedWord != null) {
          _lastMatchedWord = matchedWord;
          _score += 100;
        } else {
          _score += 50;
        }

        _collapseFullRows();
        _checkLevelComplete();
      }
    });
  }

  void _collapseFullRows() {
    final cols = _level.gridColumns;
    final remaining = <_BoardTile>[];
    for (int rStart = 0; rStart < _tiles.length; rStart += cols) {
      final end = min(rStart + cols, _tiles.length);
      final slice = _tiles.sublist(rStart, end);
      if (slice.length == cols && slice.every((t) => t.cleared)) {
        continue;
      }
      remaining.addAll(slice);
    }
    _tiles = remaining;
  }

  void _addMoreRows() {
    if (_isGameOver || _addRowsRemaining <= 0) return;
    final activeClones = _tiles
        .where((t) => !t.cleared)
        .map((t) => t.copy())
        .toList();
    if (activeClones.isEmpty) return;

    setState(() {
      _addRowsRemaining--;
      _tiles.addAll(activeClones);
      _hintIndices = [];
    });
  }

  void _showHint() {
    if (_isGameOver || _hintsRemaining <= 0) return;

    // 1. Prioritize any valid Khmer dictionary word anywhere on the board
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (int j = i + 1; j < _tiles.length; j++) {
        if (_tiles[j].cleared) continue;
        if (_findMatchedWord(i, j) != null) {
          setState(() {
            _hintsRemaining--;
            _hintIndices = [i, j];
          });
          return;
        }
      }
    }

    // 2. Fallback to identical tile pairs if no dictionary word remains
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].cleared) continue;
      for (int j = i + 1; j < _tiles.length; j++) {
        if (_tiles[j].cleared) continue;
        if (_canPair(i, j)) {
          setState(() {
            _hintsRemaining--;
            _hintIndices = [i, j];
          });
          return;
        }
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No matches left — tap Add Rows!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showTimeUpDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text("Time's Up!"),
        content: Text(
          'You ran out of time on ${_level.title}.\nScore: $_score',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop('timeout');
            },
            child: const Text('Back to Levels'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _initGame();
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  void _checkLevelComplete() {
    if (_tiles.every((t) => t.cleared)) {
      _timer?.cancel();
      _isGameOver = true;
      final timeBonus = _secondsRemaining * 5;
      final totalScore = _score + timeBonus;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Level Completed!'),
          content: Text(
            'Cleared ${_level.title}!\n\n'
            'Match Score: $_score\n'
            'Time Bonus ($_secondsRemaining s): +$timeBonus\n'
            'Total Score: $totalScore',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop('completed');
              },
              child: const Text('Back to Levels'),
            ),
            if (widget.hasNextLevel)
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop('next');
                },
                child: const Text('Next Level'),
              ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.level.title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.level.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Error loading level:\n$_error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _initGame, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }

    final isLowTime = _secondsRemaining <= 15;

    return Scaffold(
      appBar: AppBar(
        title: Text(_level.title),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isLowTime ? Colors.red.shade100 : Colors.blueGrey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLowTime ? Colors.red : Colors.blueGrey.shade200,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: isLowTime ? Colors.red : Colors.black87,
                ),
                const SizedBox(width: 4),
                Text(
                  _formattedTime,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isLowTime ? Colors.red : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _initGame,
            tooltip: 'Restart level',
            icon: const Icon(Icons.replay_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                '$_score pts',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_lastMatchedWord != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal.shade300),
                ),
                child: Column(
                  children: [
                    Text(
                      '${_lastMatchedWord!.word} (${_lastMatchedWord!.romanization})',
                      style: const TextStyle(
                        fontFamily: 'Khmer OS Siemreap',
                        fontFamilyFallback: [
                          'Noto Sans Khmer',
                          'Leelawadee UI',
                        ],
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_lastMatchedWord!.meaningKm} — ${_lastMatchedWord!.meaningEn}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Khmer OS Siemreap',
                        fontFamilyFallback: [
                          'Noto Sans Khmer',
                          'Leelawadee UI',
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: GridView.builder(
                  itemCount: _tiles.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _level.gridColumns,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemBuilder: (context, index) {
                    final tile = _tiles[index];
                    final isSelected = _selectedIndex == index;
                    final isHinted = _hintIndices.contains(index);
                    final label = _formatTileLabel(tile);

                    Color bgColor = Colors.white;
                    Color borderColor = Colors.grey.shade400;
                    if (tile.cleared) {
                      bgColor = Colors.grey.shade200;
                      borderColor = Colors.grey.shade300;
                    } else if (isSelected) {
                      bgColor = AppTheme.secondary.withValues(alpha: 0.2);
                      borderColor = AppTheme.secondary;
                    } else if (isHinted) {
                      bgColor = AppTheme.success.withValues(alpha: 0.15);
                      borderColor = AppTheme.success;
                    } else {
                      // Colorful tiles based on index like the image
                      final colorIndex = index % AppTheme.tileColors.length;
                      bgColor = AppTheme.tileColors[colorIndex]
                          .withValues(alpha: 0.35);
                      borderColor = AppTheme.tileColors[colorIndex]
                          .withValues(alpha: 0.6);
                    }

                    return GestureDetector(
                      onTap: () => _onTileTap(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: borderColor,
                            width: (isSelected || isHinted) ? 2 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Khmer OS Siemreap',
                            fontFamilyFallback: const [
                              'Noto Sans Khmer',
                              'Leelawadee UI',
                            ],
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: tile.cleared
                                ? Colors.grey.shade400
                                : Colors.black87,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  FilledButton.icon(
                    onPressed: _addRowsRemaining > 0 ? _addMoreRows : null,
                    icon: const Icon(Icons.add_rounded),
                    label: Text('Add Rows ($_addRowsRemaining)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _showHint,
                    icon: const Icon(Icons.lightbulb_outline_rounded),
                    label: const Text('Hint'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
