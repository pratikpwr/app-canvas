import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'package:app/core/accessibility/a11y.dart';
import 'package:app/core/config/app_config.dart';
import 'package:app/core/di/injection_container.dart';
import 'package:app/core/localization/locale_cubit.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:app/l10n/app_localizations.dart';

class App extends StatelessWidget {
  const App({
    required this.themeCubit,
    required this.localeCubit,
    required this.appRouter,
    super.key,
  });

  final ThemeCubit themeCubit;
  final LocaleCubit localeCubit;

  /// The router lives outside the widget tree. A rebuild of [App] then does
  /// not reset the navigation stack.
  final GoRouter appRouter;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: themeCubit),
        BlocProvider.value(value: localeCubit),
      ],
      child: Builder(
        builder: (ctx) {
          return BlocBuilder<ThemeCubit, ThemeState>(
            builder: (_, themeState) => BlocBuilder<LocaleCubit, LocaleState>(
              builder: (_, localeState) => ClampedTextScale(
                child: MaterialApp.router(
                  title: sl<AppConfig>().appName,
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  themeMode: themeState.themeMode,
                  locale: localeState.locale,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  routerConfig: appRouter,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
