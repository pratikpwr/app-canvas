import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/settings/presentation/bloc/theme_cubit.dart';

void main() {
  group('ThemeCubit', () {
    late ThemeCubit cubit;
    late ThemeMode? savedMode;

    setUp(() {
      savedMode = null;
      cubit = ThemeCubit(
        initialThemeMode: ThemeMode.system,
        onSave: (mode) async => savedMode = mode,
      );
    });

    tearDown(() => cubit.close());

    test('initial state is ThemeMode.system', () {
      expect(cubit.state.themeMode, equals(ThemeMode.system));
    });

    blocTest<ThemeCubit, ThemeState>(
      'emits dark when setThemeMode(dark) is called',
      build: () => ThemeCubit(
        initialThemeMode: ThemeMode.system,
        onSave: (_) async {},
      ),
      act: (c) => c.setThemeMode(ThemeMode.dark),
      expect: () => [
        isA<ThemeState>().having(
          (s) => s.themeMode,
          'themeMode',
          ThemeMode.dark,
        ),
      ],
    );

    test('persists via onSave callback', () async {
      await cubit.setThemeMode(ThemeMode.light);
      expect(savedMode, equals(ThemeMode.light));
    });
  });
}
