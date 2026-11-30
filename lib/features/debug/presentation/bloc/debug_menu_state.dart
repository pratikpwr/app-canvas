part of 'debug_menu_cubit.dart';

final class DebugMenuState {
  const DebugMenuState({required this.flagOverrides});

  /// Snapshot of all feature flags and their current effective values.
  final Map<FeatureFlag, bool> flagOverrides;

  DebugMenuState copyWith({Map<FeatureFlag, bool>? flagOverrides}) =>
      DebugMenuState(flagOverrides: flagOverrides ?? this.flagOverrides);
}
