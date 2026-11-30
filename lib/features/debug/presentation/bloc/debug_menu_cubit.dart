import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/feature_flags/feature_flag_service.dart';

part 'debug_menu_state.dart';

/// Owns the visible feature-flag state for the debug menu.
///
/// Delegates persistence to [FeatureFlagService.setDevOverride] so the
/// underlying service stays in sync and [FeatureFlagBuilder] widgets reflect
/// changes on their next rebuild.
class DebugMenuCubit extends Cubit<DebugMenuState> {
  DebugMenuCubit({required FeatureFlagService featureFlagService})
      : _flags = featureFlagService,
        super(DebugMenuState(flagOverrides: featureFlagService.snapshot));

  final FeatureFlagService _flags;

  /// Toggles [flag] and emits the updated snapshot.
  void toggleFlag(FeatureFlag flag) {
    _flags.setDevOverride(flag, enabled: !_flags.isEnabled(flag));
    emit(DebugMenuState(flagOverrides: _flags.snapshot));
  }
}
