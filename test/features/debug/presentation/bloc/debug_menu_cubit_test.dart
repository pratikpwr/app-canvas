import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/feature_flags/local_feature_flag_service.dart';
import 'package:app/features/debug/presentation/bloc/debug_menu_cubit.dart';

void main() {
  group('DebugMenuCubit', () {
    late LocalFeatureFlagService flagService;

    setUp(() {
      flagService = LocalFeatureFlagService();
    });

    test('initial state contains every FeatureFlag', () {
      final cubit = DebugMenuCubit(featureFlagService: flagService);
      addTearDown(cubit.close);

      for (final flag in FeatureFlag.values) {
        expect(cubit.state.flagOverrides.containsKey(flag), isTrue);
      }
    });

    test('initial state reflects devOverrides set at construction', () {
      flagService = LocalFeatureFlagService(
        devOverrides: {FeatureFlag.newHomeLayout: true},
      );
      final cubit = DebugMenuCubit(featureFlagService: flagService);
      addTearDown(cubit.close);

      expect(cubit.state.flagOverrides[FeatureFlag.newHomeLayout], isTrue);
    });

    blocTest<DebugMenuCubit, DebugMenuState>(
      'toggleFlag enables a flag that was off',
      build: () => DebugMenuCubit(featureFlagService: flagService),
      act: (cubit) => cubit.toggleFlag(FeatureFlag.newHomeLayout),
      expect: () => [
        isA<DebugMenuState>().having(
          (s) => s.flagOverrides[FeatureFlag.newHomeLayout],
          'newHomeLayout',
          isTrue,
        ),
      ],
    );

    blocTest<DebugMenuCubit, DebugMenuState>(
      'toggleFlag disables a flag that was on',
      build: () => DebugMenuCubit(
        featureFlagService: LocalFeatureFlagService(
          devOverrides: {FeatureFlag.newHomeLayout: true},
        ),
      ),
      act: (cubit) => cubit.toggleFlag(FeatureFlag.newHomeLayout),
      expect: () => [
        isA<DebugMenuState>().having(
          (s) => s.flagOverrides[FeatureFlag.newHomeLayout],
          'newHomeLayout',
          isFalse,
        ),
      ],
    );

    blocTest<DebugMenuCubit, DebugMenuState>(
      'toggleFlag also updates the underlying service',
      build: () => DebugMenuCubit(featureFlagService: flagService),
      act: (cubit) => cubit.toggleFlag(FeatureFlag.crashReportingUI),
      verify: (_) {
        expect(flagService.isEnabled(FeatureFlag.crashReportingUI), isTrue);
      },
    );

    blocTest<DebugMenuCubit, DebugMenuState>(
      'toggling one flag does not change others in emitted state',
      build: () => DebugMenuCubit(
        featureFlagService: LocalFeatureFlagService(
          devOverrides: {FeatureFlag.crashReportingUI: true},
        ),
      ),
      act: (cubit) => cubit.toggleFlag(FeatureFlag.newHomeLayout),
      expect: () => [
        isA<DebugMenuState>().having(
          (s) => s.flagOverrides[FeatureFlag.crashReportingUI],
          'crashReportingUI unchanged',
          isTrue,
        ),
      ],
    );
  });
}
