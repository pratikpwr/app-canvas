import 'package:app/core/config/flavor.dart';

/// Immutable application configuration read from compile-time dart-define
/// values injected via `--dart-define-from-file`.
///
/// ## Preferred: `.env` files (KEY=VALUE format)
///
/// Copy the matching example template, fill in your secrets, then pass it at
/// build / run time:
///
/// ```bash
/// # Development
/// flutter run --flavor dev --dart-define-from-file=.env.dev
///
/// # Staging
/// flutter run --flavor staging --dart-define-from-file=.env.staging
///
/// # Production
/// flutter build apk --flavor prod --dart-define-from-file=.env.prod
/// flutter build ipa --flavor prod --dart-define-from-file=.env.prod
/// ```
///
/// ## Alternative: JSON files
///
/// Flutter also accepts JSON (`--dart-define-from-file=config/dev.json`).
/// Both formats expose the same `String.fromEnvironment` / `bool.fromEnvironment`
/// compile-time constants — no runtime file parsing, no asset bundling,
/// secrets stay out of the app binary.
///
/// ## Required keys (see `.env.*.example` for full list)
///
/// | Key                | Type   | Default                   |
/// |--------------------|--------|---------------------------|
/// | `FLAVOR`           | String | `dev`                     |
/// | `APP_NAME`         | String | `Canvas`                  |
/// | `API_BASE_URL`     | String | `https://api.example.com` |
/// | `SENTRY_DSN`       | String | *(empty — Sentry off)*    |
/// | `ENABLE_SENTRY`    | bool   | `false`                   |
/// | `ENABLE_ANALYTICS` | bool   | `true`                    |
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.appName,
    required this.apiBaseUrl,
    required this.sentryDsn,
    required this.enableSentry,
    required this.enableAnalytics,
  });

  /// Reads configuration from compile-time dart-define values supplied via
  /// `--dart-define-from-file=.env.<flavor>` (or the JSON equivalent).
  factory AppConfig.fromEnvironment() {
    const flavorName = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    return AppConfig(
      flavor: Flavor.values.byName(flavorName),
      appName: const String.fromEnvironment('APP_NAME', defaultValue: 'Canvas'),
      apiBaseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://api.example.com',
      ),
      sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
      enableSentry: const bool.fromEnvironment('ENABLE_SENTRY'),
      enableAnalytics: const bool.fromEnvironment(
        'ENABLE_ANALYTICS',
        defaultValue: true,
      ),
    );
  }

  final Flavor flavor;
  final String appName;
  final String apiBaseUrl;

  /// Sentry project DSN. Empty string means Sentry is not configured.
  final String sentryDsn;

  /// Whether Sentry crash reporting is active. Requires a non-empty [sentryDsn]
  /// and user consent. Off by default — set `ENABLE_SENTRY=true` in `.env.prod`.
  final bool enableSentry;

  /// Whether analytics events are dispatched. On by default; gated by
  /// [ConsentService] at runtime.
  final bool enableAnalytics;

  bool get isDev => flavor == Flavor.dev;
  bool get isStaging => flavor == Flavor.staging;
  bool get isProd => flavor == Flavor.prod;

  @override
  String toString() =>
      'AppConfig(flavor: $flavor, appName: $appName, '
      'apiBaseUrl: $apiBaseUrl, enableSentry: $enableSentry, '
      'enableAnalytics: $enableAnalytics)';
}
