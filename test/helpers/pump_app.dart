import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/accessibility/a11y.dart';
import 'package:app/core/consent/consent_service.dart';
import 'package:app/core/localization/locale_cubit.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:app/l10n/app_localizations.dart';

/// Wraps [widget] in the minimal context needed for design-system / feature
/// widget tests: theme, localization, bloc providers.
extension WidgetTesterX on WidgetTester {
  Future<void> pumpApp(
    Widget widget, {
    ThemeMode themeMode = ThemeMode.light,
    Locale locale = const Locale('en'),
    List<BlocProvider> extraProviders = const [],
  }) async {
    final themeCubit = ThemeCubit(
      initialThemeMode: themeMode,
      onSave: (_) async {},
    );
    final localeCubit = LocaleCubit(
      initialLocale: locale,
      onSave: (_) async {},
    );

    await pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: themeCubit),
          BlocProvider.value(value: localeCubit),
          ...extraProviders,
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) => ClampedTextScale(
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeState.themeMode,
              locale: locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: widget),
            ),
          ),
        ),
      ),
    );
  }
}

/// Consent that always grants all permissions (for tests).
ConsentService get permissiveConsent => _PermissiveConsent();

class _PermissiveConsent implements ConsentService {
  @override
  bool get analyticsGranted => true;
  @override
  bool get crashReportingGranted => true;
  @override
  Future<void> grantAnalytics() async {}
  @override
  Future<void> revokeAnalytics() async {}
  @override
  Future<void> grantCrashReporting() async {}
  @override
  Future<void> revokeCrashReporting() async {}
}
