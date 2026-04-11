import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const primary = Color(0xFFFF4D4F);
  static const primarySecondary = Color(0xFFFF7A59);
  static const accent = Color(0xFFFFA07A);

  static const lightBackground = Color(0xFFF5F5F7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceMuted = Color(0xFFF2F2F7);
  static const lightBorder = Color(0xFFE5E5EA);
  static const lightTextPrimary = Color(0xFF111111);
  static const lightTextSecondary = Color(0xFF8E8E93);

  static const darkBackground = Color(0xFF111111);
  static const darkSurface = Color(0xFF1E1E1E);
  static const darkSurfaceMuted = Color(0xFF262626);
  static const darkBorder = Color(0xFF2C2C2E);
  static const darkTextPrimary = Color(0xFFF5F5F7);
  static const darkTextSecondary = Color(0xFF8E8E93);

  static const success = Color(0xFF12B76A);
  static const warning = Color(0xFFFFB020);

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B6B), Color(0xFFFF4D4F), Color(0xFFFF7A59)],
  );
}
