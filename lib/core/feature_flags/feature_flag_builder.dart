import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/feature_flags/feature_flag_service.dart';

/// Widget that conditionally renders [enabledChild] or [disabledChild] based
/// on a [FeatureFlag].
///
/// ```dart
/// FeatureFlagBuilder(
///   flag: FeatureFlag.newHomeLayout,
///   enabledChild: NewHomeLayout(),
///   disabledChild: LegacyHomeLayout(),
/// )
/// ```
class FeatureFlagBuilder extends StatelessWidget {
  const FeatureFlagBuilder({
    required this.flag,
    required this.enabledChild,
    super.key,
    this.disabledChild = const SizedBox.shrink(),
  });

  final FeatureFlag flag;
  final Widget enabledChild;
  final Widget disabledChild;

  @override
  Widget build(BuildContext context) {
    final service = GetIt.instance<FeatureFlagService>();
    return service.isEnabled(flag) ? enabledChild : disabledChild;
  }
}
