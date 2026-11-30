import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/config/flavor.dart';
import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/feature_flags/local_feature_flag_service.dart';
import 'package:app/features/debug/presentation/bloc/debug_menu_cubit.dart';
import 'package:app/features/debug/presentation/pages/debug_menu_page.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  const config = AppConfig(
    flavor: Flavor.dev,
    appName: 'Test App',
    apiBaseUrl: 'https://api.test.example.com',
    sentryDsn: '',
    enableSentry: false,
    enableAnalytics: true,
  );

  late LocalFeatureFlagService flagService;
  late DebugMenuCubit cubit;

  setUp(() {
    flagService = LocalFeatureFlagService();
    cubit = DebugMenuCubit(featureFlagService: flagService);
  });

  tearDown(() => cubit.close());

  Widget buildPage() => BlocProvider.value(
        value: cubit,
        child: const DebugMenuPage(config: config),
      );

  testWidgets('shows flavor in App Config section', (tester) async {
    await tester.pumpApp(buildPage());
    expect(find.text('dev'), findsOneWidget);
  });

  testWidgets('shows app name', (tester) async {
    await tester.pumpApp(buildPage());
    expect(find.text('Test App'), findsOneWidget);
  });

  testWidgets('shows API base URL', (tester) async {
    await tester.pumpApp(buildPage());
    expect(find.text('https://api.test.example.com'), findsOneWidget);
  });

  testWidgets('shows a toggle for every FeatureFlag', (tester) async {
    await tester.pumpApp(buildPage());
    for (final flag in FeatureFlag.values) {
      // skipOffstage: false because flags further down may be scrolled off.
      expect(find.text(flag.name, skipOffstage: false), findsOneWidget);
    }
  });

  testWidgets('tapping a flag toggle calls toggleFlag on the cubit',
      (tester) async {
    await tester.pumpApp(buildPage());

    final firstFlag = FeatureFlag.values.first;
    expect(cubit.state.flagOverrides[firstFlag], isFalse);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    expect(cubit.state.flagOverrides[firstFlag], isTrue);
  });

  testWidgets('toggle reflects updated state after tap', (tester) async {
    await tester.pumpApp(buildPage());

    final Switch before = tester.widget(find.byType(Switch).first);
    expect(before.value, isFalse);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    final Switch after = tester.widget(find.byType(Switch).first);
    expect(after.value, isTrue);
  });
}
