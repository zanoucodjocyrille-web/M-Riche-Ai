// ignore: deprecated_member_use
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const navy = Color(0xFF101329);
  static const violet = Color(0xFF7562E8);
  static const gold = Color(0xFFD6B56D);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: violet,
      brightness: brightness,
      primary: violet,
      secondary: gold,
      surface: isDark ? const Color(0xFF191B32) : Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF0D0F20) : const Color(0xFFF6F5FB),
      appBarTheme: AppBarTheme(
        backgroundColor:
            isDark ? const Color(0xFF0D0F20) : const Color(0xFFF6F5FB),
        foregroundColor: isDark ? Colors.white : navy,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF191B32) : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFEAE8F2),
          ),
        ),
      ),
    );
  }
}
