import 'package:flutter/material.dart';

import 'package:app/core/accessibility/a11y.dart';

/// Wrapped [Icon] that enforces a semantics label for screen readers.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticsLabel,
  });

  final IconData icon;
  final double? size;
  final Color? color;

  /// Provide a non-null value for decorative icons to suppress them from the
  /// accessibility tree, or a descriptive string for meaningful icons.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return MinTapTarget(
      child: Semantics(
        label: semanticsLabel,
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}
