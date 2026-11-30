import 'package:flutter/material.dart';

import 'package:app/core/theme/app_theme_extension.dart';
import 'package:app/core/theme/tokens/color_tokens.dart';
import 'package:app/core/theme/tokens/radius_tokens.dart';
import 'package:app/core/theme/tokens/typography_tokens.dart';

/// Builds the application [ThemeData] for light and dark modes.
///
/// Both themes are custom-built from token values; they are not stock
/// Material/Cupertino themes. Only leaf-widget imports use material.dart.
abstract final class AppTheme {
  static ThemeData get light => _buildTheme(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColorTokens.lightSeed,
          surface: AppColorTokens.lightSurface,
        ),
        tokens: AppTokens.light,
      );

  static ThemeData get dark => _buildTheme(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColorTokens.darkSeed,
          brightness: Brightness.dark,
          surface: AppColorTokens.darkSurface,
        ),
        tokens: AppTokens.dark,
      );

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required AppTokens tokens,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: AppTypography.textTheme,
      extensions: [tokens],
      scaffoldBackgroundColor: tokens.surfaceColor,
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        filled: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          minimumSize: const Size(64, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          minimumSize: const Size(64, 48),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 48),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.borderColor,
        thickness: 1,
        space: 0,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surfaceColor,
        foregroundColor: tokens.onSurfaceColor,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    );
  }
}
