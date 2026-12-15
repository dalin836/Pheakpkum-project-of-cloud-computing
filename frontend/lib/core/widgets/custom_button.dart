import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.type = ButtonType.primary,
    this.width,
    this.height = 56,
    this.icon,
    this.textStyle,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final ButtonType type;
  final double? width;
  final double height;
  final IconData? icon;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = _getColorScheme(type);
    final effectiveOnPressed = isLoading ? null : onPressed;

    return SizedBox(
      width: width,
      height: height,
      child: ElevatedButton(
        onPressed: effectiveOnPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.background,
          foregroundColor: colorScheme.foreground,
          elevation: 0,
          disabledBackgroundColor: colorScheme.background.withValues(
            alpha: 0.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 12),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style:
                          textStyle ??
                          const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Noto Sans Khmer',
                          ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  _ButtonColorScheme _getColorScheme(ButtonType type) {
    switch (type) {
      case ButtonType.primary:
        return _ButtonColorScheme(AppTheme.primary, Colors.white);
      case ButtonType.secondary:
        return _ButtonColorScheme(AppTheme.secondary, AppTheme.ink);
      case ButtonType.success:
        return _ButtonColorScheme(AppTheme.success, Colors.white);
      case ButtonType.error:
        return _ButtonColorScheme(AppTheme.error, Colors.white);
      case ButtonType.outline:
        return _ButtonColorScheme(Colors.transparent, AppTheme.primary);
      case ButtonType.ghost:
        return _ButtonColorScheme(Colors.transparent, AppTheme.textSecondary);
    }
  }
}

enum ButtonType { primary, secondary, success, error, outline, ghost }

class _ButtonColorScheme {
  final Color background;
  final Color foreground;

  _ButtonColorScheme(this.background, this.foreground);
}
