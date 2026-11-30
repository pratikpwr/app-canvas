import 'package:flutter/material.dart';

import 'package:app/core/theme/app_theme_extension.dart';

/// Token-driven horizontal divider.
class AppDivider extends StatelessWidget {
  const AppDivider({super.key, this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Divider(
      color: tokens.borderColor,
      thickness: 1,
      indent: indent,
      endIndent: indent,
      height: 1,
    );
  }
}
