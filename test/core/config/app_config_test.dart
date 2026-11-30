import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/config/flavor.dart';

void main() {
  group('AppConfig', () {
    test('fromEnvironment returns dev flavor by default', () {
      // dart-define values are compile-time constants; defaults are used here.
      final config = AppConfig.fromEnvironment();
      expect(config.flavor, equals(Flavor.dev));
      expect(config.enableSentry, isFalse);
    });

    test('isDev is true for dev flavor', () {
      const config = AppConfig(
        flavor: Flavor.dev,
        appName: 'Test',
        apiBaseUrl: 'https://api.dev.example.com',
        sentryDsn: '',
        enableSentry: false,
        enableAnalytics: true,
      );
      expect(config.isDev, isTrue);
      expect(config.isStaging, isFalse);
      expect(config.isProd, isFalse);
    });

    test('isProd is true for prod flavor', () {
      const config = AppConfig(
        flavor: Flavor.prod,
        appName: 'Starter',
        apiBaseUrl: 'https://api.example.com',
        sentryDsn: '',
        enableSentry: false,
        enableAnalytics: true,
      );
      expect(config.isProd, isTrue);
    });
  });
}
