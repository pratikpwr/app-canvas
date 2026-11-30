import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/feature_flags/feature_flag_service.dart';

/// Local feature flag provider — the default [FeatureFlagService].
///
/// Resolves flags with the following priority (highest wins):
///   1. **Runtime dev overrides** — set via [setDevOverride] from the debug menu.
///   2. **Compile-time dev overrides** — provided at DI registration via [devOverrides].
///   3. **Flag's built-in [FeatureFlag.localDefault]** — the production-safe fallback.
///
/// ## Swapping to a remote provider (LaunchDarkly, Firebase Remote Config…)
/// Create a class that `implements FeatureFlagService` and re-register it in
/// `injection_container.dart`. Every call site ([FeatureFlagBuilder], blocs) is
/// unchanged — only the DI binding changes.
///
/// ```dart
/// // injection_container.dart
/// sl.registerLazySingleton<FeatureFlagService>(
///   () => LaunchDarklyFeatureFlagService(sdkKey: config.ldSdkKey),
/// );
/// ```
class LocalFeatureFlagService implements FeatureFlagService {
  LocalFeatureFlagService({
    Map<FeatureFlag, bool> devOverrides = const {},
  })  : _compileTimeOverrides = Map.unmodifiable(devOverrides),
        _runtimeOverrides = {};

  /// Compile-time overrides set at DI time (e.g. enable flags for dev flavor).
  final Map<FeatureFlag, bool> _compileTimeOverrides;

  /// Session-only overrides applied from the debug menu. Cleared on restart.
  final Map<FeatureFlag, bool> _runtimeOverrides;

  @override
  bool isEnabled(FeatureFlag flag) =>
      _runtimeOverrides[flag] ??
      _compileTimeOverrides[flag] ??
      flag.localDefault;

  @override
  void setDevOverride(FeatureFlag flag, {required bool enabled}) {
    _runtimeOverrides[flag] = enabled;
  }

  @override
  Map<FeatureFlag, bool> get snapshot => Map.unmodifiable({
        for (final flag in FeatureFlag.values) flag: isEnabled(flag),
      });

  @override
  Future<void> initialize() async {
    // No-op: local provider has no remote source to fetch from.
    // A remote implementation would fetch and cache flag values here.
  }
}
