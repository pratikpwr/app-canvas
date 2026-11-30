import 'package:flutter/material.dart';

import 'package:app/core/accessibility/a11y.dart';
import 'package:app/core/theme/app_theme_extension.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';

/// Token-driven list tile with min tap target enforcement.
class AppListTile extends StatelessWidget {
  const AppListTile({
    required this.title,
    super.key,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.semanticsLabel,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Semantics(
      label: semanticsLabel ?? title,
      button: onTap != null,
      child: MinTapTarget(
        child: ListTile(
          leading: leading,
          title: Text(title),
          subtitle: subtitle != null ? Text(subtitle!) : null,
          trailing: trailing,
          onTap: onTap,
          tileColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          textColor: tokens.onSurfaceColor,
        ),
      ),
    );
  }
}
