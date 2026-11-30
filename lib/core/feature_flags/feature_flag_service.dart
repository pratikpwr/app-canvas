import 'package:app/core/feature_flags/feature_flag.dart';

/// Contract for feature flag evaluation.
///
/// Default implementation: [LocalFeatureFlagService] (local defaults + dev overrides).
/// Swap with LaunchDarkly, Firebase Remote Config, Statsig, etc. by registering
/// a different implementation in the DI container — every call site is unchanged.
///
/// ```dart
/// // DI registration (injection_container.dart):
/// sl.registerLazySingleton<FeatureFlagService>(
///   () => LaunchDarklyFeatureFlagService(client: sl()),
/// );
/// ```
abstract interface class FeatureFlagService {
  /// Returns the current effective value of [flag].
  bool isEnabled(FeatureFlag flag);

  /// Sets a session-only dev override for [flag].
  ///
  /// Used by the in-app debug menu to toggle flags without restarting.
  /// Production remote implementations should make this a no-op.
  void setDevOverride(FeatureFlag flag, {required bool enabled});

  /// A snapshot of all flags mapped to their current effective values.
  ///
  /// Useful for displaying the full flag state in the debug menu.
  Map<FeatureFlag, bool> get snapshot;

  /// Initialises the provider and fetches remote values if applicable.
  ///
  /// Call once at startup (after DI is ready). No-op for local providers.
  Future<void> initialize();
}
