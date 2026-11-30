import 'package:flutter/material.dart';

import 'package:app/core/theme/app_theme_extension.dart';

/// Custom app bar that can be used as a [SliverAppBar] (default) or a boxed
/// [AppBar] fallback.
///
/// The sliver variant is pinned by default and uses token colors.
class AppBarComponent extends StatelessWidget {
  const AppBarComponent({
    required this.title,
    super.key,
    this.leading,
    this.actions,
    this.pinned = true,
    this.floating = false,
    this.snap = false,
    this.expandedHeight,
    this.flexibleSpace,
  });

  final String title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool pinned;
  final bool floating;
  final bool snap;
  final double? expandedHeight;
  final Widget? flexibleSpace;

  /// Returns a [SliverAppBar] for use inside [CustomScrollView].
  Widget asSliver(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return SliverAppBar(
      title: Text(title),
      leading: leading,
      actions: actions,
      pinned: pinned,
      floating: floating,
      snap: snap,
      expandedHeight: expandedHeight,
      flexibleSpace: flexibleSpace,
      backgroundColor: tokens.surfaceColor,
      foregroundColor: tokens.onSurfaceColor,
      elevation: 0,
      scrolledUnderElevation: 1,
    );
  }

  /// Returns a standard [AppBar] for non-scroll layouts.
  PreferredSizeWidget asBox(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return AppBar(
      title: Text(title),
      leading: leading,
      actions: actions,
      backgroundColor: tokens.surfaceColor,
      foregroundColor: tokens.onSurfaceColor,
      elevation: 0,
      scrolledUnderElevation: 1,
    );
  }

  @override
  Widget build(BuildContext context) => asSliver(context);
}
