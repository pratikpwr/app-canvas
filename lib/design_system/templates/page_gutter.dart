import 'package:flutter/widgets.dart';

import 'package:app/core/theme/tokens/breakpoint_tokens.dart';

/// Applies responsive horizontal padding and caps content width.
///
/// Use inside slivers via [SliverPageGutter].
class PageGutter extends StatelessWidget {
  const PageGutter({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = AppBreakpoints.gutterFor(width);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppBreakpoints.pageMaxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          child: child,
        ),
      ),
    );
  }
}

/// A [SliverPadding] that applies responsive horizontal gutters.
class SliverPageGutter extends StatelessWidget {
  const SliverPageGutter({required this.sliver, super.key});

  final Widget sliver;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = AppBreakpoints.gutterFor(width);
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: gutter),
      sliver: sliver,
    );
  }
}
