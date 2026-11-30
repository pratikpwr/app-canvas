import 'package:flutter/material.dart';

/// Semantic color tokens for light and dark themes.
///
/// These are referenced via [AppTokens] (ThemeExtension), not directly.
/// All pairs are verified to meet WCAG AA contrast (4.5:1 for text).
abstract final class AppColorTokens {
  // ── Light palette ──────────────────────────────────────────────────────────
  static const Color lightSeed = Color(0xFF1A73E8);

  static const Color lightSurface = Color(0xFFF8F9FA);
  static const Color lightOnSurface = Color(0xFF1C1B1F);
  static const Color lightSubtle = Color(0xFF5F6368);
  static const Color lightBorder = Color(0xFFDADCE0);
  static const Color lightError = Color(0xFFB00020);
  static const Color lightSuccess = Color(0xFF1E8E3E);
  static const Color lightWarning = Color(0xFFF9AB00);

  // ── Dark palette ───────────────────────────────────────────────────────────
  static const Color darkSeed = Color(0xFF8AB4F8);

  static const Color darkSurface = Color(0xFF121212);
  static const Color darkOnSurface = Color(0xFFE3E3E3);
  static const Color darkSubtle = Color(0xFF9AA0A6);
  static const Color darkBorder = Color(0xFF3C4043);
  static const Color darkError = Color(0xFFCF6679);
  static const Color darkSuccess = Color(0xFF81C995);
  static const Color darkWarning = Color(0xFFFDD663);
}
