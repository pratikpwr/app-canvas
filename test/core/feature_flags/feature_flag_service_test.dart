import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/feature_flags/local_feature_flag_service.dart';

void main() {
  group('LocalFeatureFlagService', () {
    group('isEnabled – resolution order', () {
      test('returns flag localDefault when no overrides are set', () {
        final service = LocalFeatureFlagService();
        for (final flag in FeatureFlag.values) {
          expect(service.isEnabled(flag), equals(flag.localDefault));
        }
      });

      test('compile-time devOverride wins over localDefault', () {
        final service = LocalFeatureFlagService(
          devOverrides: {FeatureFlag.newHomeLayout: true},
        );
        expect(service.isEnabled(FeatureFlag.newHomeLayout), isTrue);
      });

      test('runtime override wins over compile-time devOverride', () {
        final service = LocalFeatureFlagService(
          devOverrides: {FeatureFlag.newHomeLayout: false},
        );
        service.setDevOverride(FeatureFlag.newHomeLayout, enabled: true);
        expect(service.isEnabled(FeatureFlag.newHomeLayout), isTrue);
      });

      test('unrelated flags are unaffected by overrides', () {
        final service = LocalFeatureFlagService(
          devOverrides: {FeatureFlag.crashReportingUI: true},
        );
        expect(
          service.isEnabled(FeatureFlag.newHomeLayout),
          equals(FeatureFlag.newHomeLayout.localDefault),
        );
      });
    });

    group('setDevOverride', () {
      test('enables a flag that was off', () {
        final service = LocalFeatureFlagService();
        service.setDevOverride(FeatureFlag.newHomeLayout, enabled: true);
        expect(service.isEnabled(FeatureFlag.newHomeLayout), isTrue);
      });

      test('disables a flag that was on via devOverrides', () {
        final service = LocalFeatureFlagService(
          devOverrides: {FeatureFlag.newHomeLayout: true},
        );
        service.setDevOverride(FeatureFlag.newHomeLayout, enabled: false);
        expect(service.isEnabled(FeatureFlag.newHomeLayout), isFalse);
      });

      test('toggling one flag does not affect others', () {
        final service = LocalFeatureFlagService(
          devOverrides: {FeatureFlag.crashReportingUI: true},
        );
        service.setDevOverride(FeatureFlag.newHomeLayout, enabled: true);
        expect(service.isEnabled(FeatureFlag.crashReportingUI), isTrue);
        expect(service.isEnabled(FeatureFlag.newHomeLayout), isTrue);
      });
    });

    group('snapshot', () {
      test('contains every FeatureFlag', () {
        final service = LocalFeatureFlagService();
        final snap = service.snapshot;
        for (final flag in FeatureFlag.values) {
          expect(snap.containsKey(flag), isTrue);
        }
      });

      test('reflects effective values including runtime overrides', () {
        final service = LocalFeatureFlagService();
        service.setDevOverride(FeatureFlag.newHomeLayout, enabled: true);
        expect(service.snapshot[FeatureFlag.newHomeLayout], isTrue);
      });

      test('is unmodifiable', () {
        final service = LocalFeatureFlagService();
        expect(
          () => service.snapshot[FeatureFlag.newHomeLayout] = true,
          throwsUnsupportedError,
        );
      });
    });

    test('initialize completes without error', () async {
      final service = LocalFeatureFlagService();
      await expectLater(service.initialize(), completes);
    });
  });
}
