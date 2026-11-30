import 'package:flutter/material.dart';

import 'package:app/core/theme/tokens/color_tokens.dart';
import 'package:app/core/theme/tokens/radius_tokens.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';

/// Custom [ThemeExtension] that exposes semantic design tokens.
///
/// Access via: `Theme.of(context).extension<AppTokens>()!`
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.surfaceColor,
    required this.onSurfaceColor,
    required this.subtleColor,
    required this.borderColor,
    required this.errorColor,
    required this.successColor,
    required this.warningColor,
  });

  // ── Semantic colors ─────────────────────────────────────────────────────
  final Color surfaceColor;
  final Color onSurfaceColor;
  final Color subtleColor;
  final Color borderColor;
  final Color errorColor;
  final Color successColor;
  final Color warningColor;

  // ── Spacing (convenience access — same values as AppSpacing statics) ────
  static const double xs = AppSpacing.xs;
  static const double sm = AppSpacing.sm;
  static const double md = AppSpacing.md;
  static const double lg = AppSpacing.lg;
  static const double xl = AppSpacing.xl;
  static const double xxl = AppSpacing.xxl;
  static const double pageGutter = AppSpacing.pageGutter;

  // ── Radius ──────────────────────────────────────────────────────────────
  static const double radiusSm = AppRadius.sm;
  static const double radiusMd = AppRadius.md;
  static const double radiusLg = AppRadius.lg;
  static const double radiusFull = AppRadius.full;

  static AppTokens get light => const AppTokens(
        surfaceColor: AppColorTokens.lightSurface,
        onSurfaceColor: AppColorTokens.lightOnSurface,
        subtleColor: AppColorTokens.lightSubtle,
        borderColor: AppColorTokens.lightBorder,
        errorColor: AppColorTokens.lightError,
        successColor: AppColorTokens.lightSuccess,
        warningColor: AppColorTokens.lightWarning,
      );

  static AppTokens get dark => const AppTokens(
        surfaceColor: AppColorTokens.darkSurface,
        onSurfaceColor: AppColorTokens.darkOnSurface,
        subtleColor: AppColorTokens.darkSubtle,
        borderColor: AppColorTokens.darkBorder,
        errorColor: AppColorTokens.darkError,
        successColor: AppColorTokens.darkSuccess,
        warningColor: AppColorTokens.darkWarning,
      );

  @override
  AppTokens copyWith({
    Color? surfaceColor,
    Color? onSurfaceColor,
    Color? subtleColor,
    Color? borderColor,
    Color? errorColor,
    Color? successColor,
    Color? warningColor,
  }) {
    return AppTokens(
      surfaceColor: surfaceColor ?? this.surfaceColor,
      onSurfaceColor: onSurfaceColor ?? this.onSurfaceColor,
      subtleColor: subtleColor ?? this.subtleColor,
      borderColor: borderColor ?? this.borderColor,
      errorColor: errorColor ?? this.errorColor,
      successColor: successColor ?? this.successColor,
      warningColor: warningColor ?? this.warningColor,
    );
  }

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t)!,
      onSurfaceColor: Color.lerp(onSurfaceColor, other.onSurfaceColor, t)!,
      subtleColor: Color.lerp(subtleColor, other.subtleColor, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      errorColor: Color.lerp(errorColor, other.errorColor, t)!,
      successColor: Color.lerp(successColor, other.successColor, t)!,
      warningColor: Color.lerp(warningColor, other.warningColor, t)!,
    );
  }
}
