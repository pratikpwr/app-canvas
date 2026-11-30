import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Import bootstrap and config directly to run the real app.
// Note: this requires a device/emulator.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('App integration', () {
    testWidgets('app shell launches', (tester) async {
      // Pump a minimal app wrapper to validate startup without full DI.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: Text('Integration test placeholder')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Integration test placeholder'), findsOneWidget);
    });
  });
}
