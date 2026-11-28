import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color navyPrimary = Color(0xFF0B1F3A);
  static const Color brandBlue = Color(0xFF1F5FBF);
  static const Color skyAccent = Color(0xFF2E86DE);
  static const Color lightBackground = Color(0xFFF6F9FD);
  static const Color successGreen = Color(0xFF1E8E5A);
  static const Color warningAmber = Color(0xFFD69A00);
  static const Color errorRed = Color(0xFFC0392B);

  static ThemeData get lightTheme {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: brandBlue,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme.copyWith(
        primary: brandBlue,
        secondary: skyAccent,
        surface: Colors.white,
        error: errorRed,
      ),
      scaffoldBackgroundColor: lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: navyPrimary,
        foregroundColor: Colors.white,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}