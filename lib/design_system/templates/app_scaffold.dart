import 'package:flutter/material.dart';

import 'package:app/core/theme/platform_adaptive.dart';
import 'package:app/design_system/organisms/app_bar_component.dart';

/// Sliver-first scaffold that wraps content in a [CustomScrollView].
///
/// Pass content as [slivers]. The title renders in a pinned [SliverAppBar].
/// Use [SliverPageGutter] around slivers for responsive horizontal padding.
///
/// For non-scrolling layouts, pass [body] instead of [slivers] and set
/// [useSlivers] to `false`.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.title,
    super.key,
    this.slivers = const [],
    this.body,
    this.useSlivers = true,
    this.actions,
    this.leading,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.backgroundColor,
    this.resizeToAvoidBottomInset,
  });

  final String title;
  final List<Widget> slivers;
  final Widget? body;
  final bool useSlivers;
  final List<Widget>? actions;
  final Widget? leading;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    if (!useSlivers) {
      return Scaffold(
        appBar: AppBarComponent(title: title, leading: leading, actions: actions)
            .asBox(context),
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
        backgroundColor: backgroundColor,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: CustomScrollView(
        physics: PlatformAdaptive.scrollPhysics,
        slivers: [
          AppBarComponent(
            title: title,
            leading: leading,
            actions: actions,
          ).asSliver(context),
          ...slivers,
        ],
      ),
    );
  }
}
