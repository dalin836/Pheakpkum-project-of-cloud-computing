import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Background colors - light blue gradient like the images
  static const Color canvas = Color(0xFFE3F2FD); // Light blue background
  static const Color canvasStart = Color(0xFFE3F2FD);
  static const Color canvasEnd = Color(0xFFBBDEFB);

  // Text colors
  static const Color ink = Color(0xFF1F2937);
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF3F4F6);
  static const Color surface = Color(0xFFFFFFFF);

  // Brand colors - vibrant like the images
  static const Color primary = Color(0xFF5267D8);
  static const Color primaryLight = Color(0xFFE8EBFD);
  static const Color secondary = Color(0xFFFFC107); // Yellow/Gold
  static const Color secondaryLight = Color(0xFFFFF3D6);
  static const Color success = Color(0xFF22C55E); // Green
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF59E0B); // Orange
  static const Color warningLight = Color(0xFFFEF3C7);

  // Difficulty colors - match images exactly
  static const Color easyColor = Color(0xFF3B82F6); // Blue
  static const Color mediumColor = Color(0xFFF59E0B); // Yellow/Amber
  static const Color hardColor = Color(0xFFEF4444); // Red/Orange

  // Floating circle colors for splash/loading backgrounds (Khmer letters)
  static const Color circleKhmerKa = Color(0xFFE0E0D1); // Light beige/gray for ក
  static const Color circleKhmerKha = Color(0xFFFFF0B3); // Light yellow for ខ
  static const Color circleKhmerKo = Color(0xFFE3F2FD); // Light blue for គ
  static const Color circleKhmerKho = Color(0xFFE1BEE7); // Light purple for ឃ

  // Colorful tile colors for game board
  static const List<Color> tileColors = [
    Color(0xFFFFD54F), // Yellow
    Color(0xFFFFB74D), // Orange
    Color(0xFF42A5F5), // Blue
    Color(0xFFCE93D8), // Purple
    Color(0xFF81C784), // Green
    Color(0xFFFFAB91), // Peach
    Color(0xFF90CAF9), // Light blue
    Color(0xFFFFE082), // Light yellow
  ];

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: canvas,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: error,
        onPrimary: Colors.white,
        onSecondary: ink,
        onSurface: ink,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: ink),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}
