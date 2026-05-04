import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFFFAFAF8);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFEBEBEB);
  static const border2 = Color(0xFFF0F0F0);
  static const textPrimary = Color(0xFF0E0E0E);
  static const muted = Color(0xFF8A8A8A);
  static const accent = Color(0xFF1A1A1A);
  static const blue = Color(0xFF3D5AFE);
  static const blueLight = Color(0xFFEEF0FF);
  static const red = Color(0xFFFF4B6E);
  static const green = Color(0xFF00C48C);
  static const orange = Color(0xFFFF9A00);
  static const purple = Color(0xFFA855F7);

  static const avatarColors = [
    Color(0xFF3D5AFE),
    Color(0xFF00C48C),
    Color(0xFFFF9A00),
    Color(0xFFA855F7),
    Color(0xFFFF4B6E),
    Color(0xFF06B6D4),
  ];

  static Color avatarColor(String? username) {
    if (username == null || username.isEmpty) return avatarColors[0];
    return avatarColors[username.codeUnitAt(0) % avatarColors.length];
  }
}

ThemeData get appTheme => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.blue,
        background: AppColors.bg,
        surface: AppColors.surface,
      ),
      scaffoldBackgroundColor: AppColors.bg,
      fontFamily: 'SF Pro Display',
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.blue, width: 2),
        ),
        hintStyle: const TextStyle(color: AppColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 15),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          elevation: 0,
        ),
      ),
    );
