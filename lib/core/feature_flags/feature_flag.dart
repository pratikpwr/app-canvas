/// Every feature flag in the application.
///
/// Each flag carries its own [localDefault] and [remoteKey] so there is a
/// single source of truth — no separate maps to keep in sync.
///
/// **Adding a flag:**
/// ```dart
/// newCheckout(localDefault: false, remoteKey: 'new-checkout'),
/// ```
/// The local default should be the production-safe value (usually `false`).
/// The remote key must match the key configured in your remote provider.
enum FeatureFlag {
  /// Experimental new home screen layout. Safe to enable in dev.
  newHomeLayout(localDefault: false, remoteKey: 'new-home-layout'),

  /// Detailed crash reporting UI shown to QA/internal testers.
  crashReportingUI(localDefault: false, remoteKey: 'crash-reporting-ui'),

  /// In-app debug menu. Enabled automatically in the dev flavor.
  debugMenu(localDefault: false, remoteKey: 'debug-menu');

  const FeatureFlag({required this.localDefault, required this.remoteKey});

  /// Safe fallback value used when no remote or dev override is available.
  final bool localDefault;

  /// Key used by remote flag providers (LaunchDarkly, Firebase Remote Config…).
  final String remoteKey;
}
