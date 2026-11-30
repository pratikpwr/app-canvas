import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/design_system/atoms/app_button.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('AppButton', () {
    testWidgets('primary button renders its label', (tester) async {
      await tester.pumpApp(
        AppButton.primary(
          label: 'Tap me',
          onPressed: () {},
        ),
      );
      expect(find.text('Tap me'), findsOneWidget);
    });

    testWidgets('secondary button renders its label', (tester) async {
      await tester.pumpApp(
        AppButton.secondary(
          label: 'Cancel',
          onPressed: () {},
        ),
      );
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('disabled when onPressed is null', (tester) async {
      await tester.pumpApp(
        AppButton.primary(label: 'Disabled', onPressed: null),
      );
      final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(btn.onPressed, isNull);
    });

    testWidgets('shows CircularProgressIndicator when isLoading', (tester) async {
      await tester.pumpApp(
        AppButton.primary(
          label: 'Loading',
          onPressed: () {},
          isLoading: true,
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading'), findsNothing);
    });

    testWidgets('meets minimum 48px tap target height', (tester) async {
      await tester.pumpApp(
        AppButton.primary(label: 'Accessible', onPressed: () {}),
      );
      final size = tester.getSize(find.byType(ElevatedButton));
      expect(size.height, greaterThanOrEqualTo(48));
    });
  });
}
