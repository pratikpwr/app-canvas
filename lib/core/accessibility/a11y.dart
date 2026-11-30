import 'package:flutter/material.dart';

import 'package:app/core/theme/tokens/spacing_tokens.dart';

/// Accessibility helpers for the design system.
///
/// - [MinTapTarget] ensures a 48×48 hit area (WCAG 2.5.5).
/// - [clampedTextScale] prevents layout overflow from very large font scales.
/// - [resolvedDuration] respects the OS "reduce motion" flag.
abstract final class A11y {
  /// Safe text scale factor range.
  static const double minTextScale = 0.85;
  static const double maxTextScale = 1.4;

  /// Clamps [TextScaler] to safe range.
  static TextScaler clampedScaler(BuildContext context) {
    final raw = MediaQuery.textScalerOf(context).scale(1);
    final clamped = raw.clamp(minTextScale, maxTextScale);
    return TextScaler.linear(clamped);
  }

  /// Returns [duration] or [AppDuration.instant] when reduce-motion is on.
  static Duration resolvedDuration(BuildContext context, Duration duration) {
    if (MediaQuery.of(context).disableAnimations) return Duration.zero;
    return duration;
  }
}

/// Wraps [child] in a minimum 48×48 hit area while keeping visual size.
class MinTapTarget extends StatelessWidget {
  const MinTapTarget({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTapTarget,
        minHeight: AppSpacing.minTapTarget,
      ),
      child: child,
    );
  }
}

/// A [MaterialApp]-level text-scale wrapper that clamps the scale factor.
class ClampedTextScale extends StatelessWidget {
  const ClampedTextScale({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final clamped = A11y.clampedScaler(context);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: clamped),
      child: child,
    );
  }
}
