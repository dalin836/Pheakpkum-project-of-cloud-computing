import 'package:flutter/material.dart';

import '../../game/presentation/game_screen.dart';
import '../data/level_api.dart';
import '../domain/game_level.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({this.levelLoader, super.key});

  final Future<List<GameLevel>> Function()? levelLoader;

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  final LevelApi _levelApi = LevelApi();
  late Future<List<GameLevel>> _levels;

  int _unlockedUpTo = 1;
  final Set<int> _completedLevels = {};

  @override
  void initState() {
    super.initState();
    _levels = _fetchLevels();
  }

  @override
  void dispose() {
    _levelApi.close();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _levels = _fetchLevels();
    });
  }

  Future<List<GameLevel>> _fetchLevels() {
    return widget.levelLoader?.call() ?? _levelApi.fetchLevels();
  }

  Color _difficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return AppTheme.easyColor;
      case 'medium':
        return AppTheme.mediumColor;
      case 'hard':
        return AppTheme.hardColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  String _difficultyLabel(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return AppStrings.levelEasy;
      case 'medium':
        return AppStrings.levelMedium;
      case 'hard':
        return AppStrings.levelHard;
      default:
        return difficulty;
    }
  }

  String _formatSeconds(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _openLevel(List<GameLevel> allLevels, int index) async {
    final level = allLevels[index];
    final nextLevel = (index + 1 < allLevels.length)
        ? allLevels[index + 1]
        : null;

    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (context) =>
            GameScreen(level: level, hasNextLevel: nextLevel != null),
      ),
    );

    if (!mounted) return;

    if (result == 'completed' || result == 'next') {
      setState(() {
        _completedLevels.add(level.id);
        if (level.id + 1 > _unlockedUpTo) {
          _unlockedUpTo = level.id + 1;
        }
      });

      if (result == 'next' && nextLevel != null) {
        await _openLevel(allLevels, index + 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ជ្រើសស្នើសម្រាប់',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                          fontFamily: 'Noto Sans Khmer',
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: AppTheme.secondary,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              '240',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.secondary,
                                fontFamily: 'Noto Sans Khmer',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.levelsSubtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      fontFamily: 'Noto Sans Khmer',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<GameLevel>>(
                future: _levels,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _MessageState(
                      icon: Icons.cloud_off_rounded,
                      title: 'មិនអាចផ្ទុកក្រងរបៀបបាន',
                      message: 'Check that the API is running.\n${snapshot.error}',
                      actionLabel: 'ព្យាបាលវិញ',
                      onAction: _reload,
                    );
                  }

                  if (!snapshot.hasData) {
                    return _MessageState(
                      icon: Icons.error_outline_rounded,
                      title: 'មិនមានទិន្នន័យក្រងរបៀប',
                      message: 'Refresh the level list and try again.',
                      actionLabel: 'Refresh',
                      onAction: _reload,
                    );
                  }

                  final levels = snapshot.data!;
                  if (levels.isEmpty) {
                    return _MessageState(
                      icon: Icons.extension_rounded,
                      title: 'Your Khmer word journey starts here',
                      message: 'No levels have been published yet.',
                      actionLabel: 'Refresh',
                      onAction: _reload,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: levels.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final level = levels[index];
                      final isUnlocked = level.id <= _unlockedUpTo;
                      final isCompleted = _completedLevels.contains(level.id);
                      final badgeColor = _difficultyColor(level.difficulty);

                      return Opacity(
                        opacity: isUnlocked ? 1.0 : 0.55,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.border),
                            boxShadow: isUnlocked
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: isCompleted
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: AppTheme.success,
                                        size: 24,
                                      )
                                    : isUnlocked
                                        ? Text(
                                            '${level.id}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                              color: badgeColor,
                                              fontFamily: 'Noto Sans Khmer',
                                            ),
                                          )
                                        : const Icon(
                                            Icons.lock_rounded,
                                            size: 20,
                                            color: AppTheme.textSecondary,
                                          ),
                              ),
                            ),
                            title: Text(
                              _difficultyLabel(level.difficulty),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.ink,
                                fontFamily: 'Noto Sans Khmer',
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      level.difficulty,
                                      style: TextStyle(
                                        color: badgeColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        fontFamily: 'Noto Sans Khmer',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Icon(
                                    Icons.timer_outlined,
                                    size: 14,
                                    color: AppTheme.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _formatSeconds(level.timeLimitSeconds),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                      fontFamily: 'Noto Sans Khmer',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: isUnlocked
                                    ? AppTheme.secondary
                                    : AppTheme.border,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: isUnlocked
                                  ? const Icon(
                                      Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    )
                                  : const Icon(
                                      Icons.lock_rounded,
                                      color: AppTheme.textSecondary,
                                      size: 20,
                                    ),
                            ),
                            onTap: () {
                              if (!isUnlocked) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Complete Level ${level.id - 1} first to unlock!',
                                      style: const TextStyle(
                                        fontFamily: 'Noto Sans Khmer',
                                      ),
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                                return;
                              }
                              _openLevel(levels, index);
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
                fontFamily: 'Noto Sans Khmer',
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Noto Sans Khmer',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
