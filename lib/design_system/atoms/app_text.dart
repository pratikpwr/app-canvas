import 'package:flutter/material.dart';

import 'package:app/core/accessibility/a11y.dart';

/// Text scale variant used by [AppText] named constructors.
enum AppTextStyle {
  displayLarge,
  headlineMedium,
  titleLarge,
  titleMedium,
  bodyLarge,
  bodyMedium,
  labelLarge,
}

/// Semantic text widget backed by the active [TextTheme].
class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    this.style,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.semanticsLabel,
  });

  factory AppText.displayLarge(
    String text, {
    Key? key,
    Color? color,
    TextAlign? textAlign,
  }) =>
      AppText(
        text,
        key: key,
        style: AppTextStyle.displayLarge,
        color: color,
        textAlign: textAlign,
      );

  factory AppText.headlineMedium(
    String text, {
    Key? key,
    Color? color,
    TextAlign? textAlign,
  }) =>
      AppText(
        text,
        key: key,
        style: AppTextStyle.headlineMedium,
        color: color,
        textAlign: textAlign,
      );

  factory AppText.titleLarge(
    String text, {
    Key? key,
    Color? color,
    TextAlign? textAlign,
  }) =>
      AppText(
        text,
        key: key,
        style: AppTextStyle.titleLarge,
        color: color,
        textAlign: textAlign,
      );

  factory AppText.titleMedium(
    String text, {
    Key? key,
    Color? color,
    TextAlign? textAlign,
  }) =>
      AppText(
        text,
        key: key,
        style: AppTextStyle.titleMedium,
        color: color,
        textAlign: textAlign,
      );

  factory AppText.bodyLarge(
    String text, {
    Key? key,
    Color? color,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
  }) =>
      AppText(
        text,
        key: key,
        style: AppTextStyle.bodyLarge,
        color: color,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );

  factory AppText.bodyMedium(
    String text, {
    Key? key,
    Color? color,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
  }) =>
      AppText(
        text,
        key: key,
        style: AppTextStyle.bodyMedium,
        color: color,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );

  factory AppText.labelLarge(
    String text, {
    Key? key,
    Color? color,
  }) =>
      AppText(text, key: key, style: AppTextStyle.labelLarge, color: color);

  final String text;
  final AppTextStyle? style;
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final resolved = _resolveStyle(tt, style);
    return Text(
      text,
      style: color != null ? resolved?.copyWith(color: color) : resolved,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      textScaler: A11y.clampedScaler(context),
      semanticsLabel: semanticsLabel,
    );
  }

  static TextStyle? _resolveStyle(TextTheme tt, AppTextStyle? style) =>
      switch (style) {
        null => null,
        AppTextStyle.displayLarge => tt.displayLarge,
        AppTextStyle.headlineMedium => tt.headlineMedium,
        AppTextStyle.titleLarge => tt.titleLarge,
        AppTextStyle.titleMedium => tt.titleMedium,
        AppTextStyle.bodyLarge => tt.bodyLarge,
        AppTextStyle.bodyMedium => tt.bodyMedium,
        AppTextStyle.labelLarge => tt.labelLarge,
      };
}
