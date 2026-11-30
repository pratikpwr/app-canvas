import 'package:flutter/material.dart';

import 'package:app/core/accessibility/a11y.dart';
import 'package:app/core/theme/tokens/radius_tokens.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';

enum AppButtonVariant { primary, secondary, text }

/// Token-driven button with accessibility guarantees (min 48×48 tap target).
class AppButton extends StatelessWidget {
  const AppButton._({
    required this.label,
    required this.onPressed,
    required AppButtonVariant variant,
    super.key,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.semanticsLabel,
  }) : _variant = variant;

  factory AppButton.primary({
    required String label,
    required VoidCallback? onPressed,
    Key? key,
    Widget? icon,
    bool isLoading = false,
    bool isFullWidth = false,
    String? semanticsLabel,
  }) =>
      AppButton._(
        label: label,
        onPressed: onPressed,
        variant: AppButtonVariant.primary,
        key: key,
        icon: icon,
        isLoading: isLoading,
        isFullWidth: isFullWidth,
        semanticsLabel: semanticsLabel,
      );

  factory AppButton.secondary({
    required String label,
    required VoidCallback? onPressed,
    Key? key,
    Widget? icon,
    bool isLoading = false,
    bool isFullWidth = false,
    String? semanticsLabel,
  }) =>
      AppButton._(
        label: label,
        onPressed: onPressed,
        variant: AppButtonVariant.secondary,
        key: key,
        icon: icon,
        isLoading: isLoading,
        isFullWidth: isFullWidth,
        semanticsLabel: semanticsLabel,
      );

  factory AppButton.text({
    required String label,
    required VoidCallback? onPressed,
    Key? key,
    Widget? icon,
    String? semanticsLabel,
  }) =>
      AppButton._(
        label: label,
        onPressed: onPressed,
        variant: AppButtonVariant.text,
        key: key,
        icon: icon,
        semanticsLabel: semanticsLabel,
      );

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant _variant;
  final Widget? icon;
  final bool isLoading;
  final bool isFullWidth;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label);

    final btn = switch (_variant) {
      AppButtonVariant.primary => _buildElevated(child),
      AppButtonVariant.secondary => _buildOutlined(child),
      AppButtonVariant.text => _buildText(child),
    };

    return isFullWidth
        ? SizedBox(width: double.infinity, child: MinTapTarget(child: btn))
        : MinTapTarget(child: btn);
  }

  Widget _buildElevated(Widget child) {
    final style = ElevatedButton.styleFrom(
      minimumSize: const Size(64, AppSpacing.minTapTarget),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    );
    final button = icon != null && !isLoading
        ? ElevatedButton.icon(
            onPressed: onPressed,
            icon: icon!,
            label: child,
            style: style,
          )
        : ElevatedButton(onPressed: onPressed, style: style, child: child);

    return Semantics(label: semanticsLabel, child: button);
  }

  Widget _buildOutlined(Widget child) {
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(64, AppSpacing.minTapTarget),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    );
    final button = icon != null && !isLoading
        ? OutlinedButton.icon(
            onPressed: onPressed,
            icon: icon!,
            label: child,
            style: style,
          )
        : OutlinedButton(onPressed: onPressed, style: style, child: child);

    return Semantics(label: semanticsLabel, child: button);
  }

  Widget _buildText(Widget child) {
    return Semantics(
      label: semanticsLabel,
      child: TextButton(onPressed: onPressed, child: child),
    );
  }
}
