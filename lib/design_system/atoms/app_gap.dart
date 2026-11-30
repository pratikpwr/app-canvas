import 'package:flutter/widgets.dart';

import 'package:app/core/theme/tokens/spacing_tokens.dart';

/// Fixed-size spacing widget. Use named constructors for semantic clarity.
class AppGap extends StatelessWidget {
  const AppGap(this._size, {super.key});

  const AppGap.xs({Key? key}) : this(AppSpacing.xs, key: key);
  const AppGap.sm({Key? key}) : this(AppSpacing.sm, key: key);
  const AppGap.md({Key? key}) : this(AppSpacing.md, key: key);
  const AppGap.lg({Key? key}) : this(AppSpacing.lg, key: key);
  const AppGap.xl({Key? key}) : this(AppSpacing.xl, key: key);
  const AppGap.xxl({Key? key}) : this(AppSpacing.xxl, key: key);

  final double _size;

  @override
  Widget build(BuildContext context) => SizedBox(height: _size, width: _size);
}
