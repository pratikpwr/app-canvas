import 'package:app/bootstrap.dart';
import 'package:app/core/config/app_config.dart';

/// Single entrypoint for all flavors.
///
/// Flavor + environment are injected at build time via
/// `--dart-define-from-file=config/[flavor].json`
///
/// Examples:
/// ```
/// flutter run --flavor dev --dart-define-from-file=config/dev.json
/// flutter run --flavor staging --dart-define-from-file=config/staging.json
/// flutter run --flavor prod --dart-define-from-file=config/prod.json
/// ```
void main() => bootstrap(AppConfig.fromEnvironment());
