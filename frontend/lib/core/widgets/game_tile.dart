import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/levels/domain/game_level.dart';

class GameTile extends StatelessWidget {
  const GameTile({
    super.key,
    required this.tile,
    required this.isSelected,
    required this.isMatched,
    required this.onTap,
  });

  final TilePiece tile;
  final bool isSelected;
  final bool isMatched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    BorderSide borderSide;

    if (isMatched) {
      backgroundColor = AppTheme.success.withValues(alpha: 0.2);
      textColor = AppTheme.success;
      borderSide = const BorderSide(color: AppTheme.success, width: 2);
    } else if (isSelected) {
      backgroundColor = AppTheme.primary.withValues(alpha: 0.2);
      textColor = AppTheme.primary;
      borderSide = const BorderSide(color: AppTheme.primary, width: 2);
    } else {
      backgroundColor = AppTheme.surface;
      textColor = AppTheme.textPrimary;
      borderSide = BorderSide.none;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: isMatched || isSelected
              ? Border.all(color: borderSide.color, width: borderSide.width)
              : null,
          boxShadow: isMatched
              ? [
                  BoxShadow(
                    color: AppTheme.success.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            tile.char,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: textColor,
              fontFamily: 'Noto Sans Khmer',
            ),
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.color = AppTheme.primary,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 24, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
              fontFamily: 'Noto Sans Khmer',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
              fontFamily: 'Noto Sans Khmer',
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
