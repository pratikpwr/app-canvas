import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/di/injection_container.dart';
import 'package:app/core/localization/locale_cubit.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/design_system/molecules/app_list_tile.dart';
import 'package:app/design_system/molecules/locale_tile.dart';
import 'package:app/design_system/molecules/theme_mode_tile.dart';
import 'package:app/design_system/templates/app_scaffold.dart';
import 'package:app/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:app/l10n/app_localizations.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppScaffold(
      title: l10n.settings,
      slivers: [
        SliverList.list(
          children: [
            AppListTile(
              title: l10n.aiModel,
              subtitle: l10n.aiModelSubtitle,
              leading: const Icon(Icons.auto_awesome_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.aiSettings),
            ),
            const Divider(),
            BlocBuilder<ThemeCubit, ThemeState>(
              builder: (context, themeState) {
                return ThemeModeTile(
                  currentMode: themeState.themeMode,
                  onChanged: context.read<ThemeCubit>().setThemeMode,
                );
              },
            ),
            BlocBuilder<LocaleCubit, LocaleState>(
              builder: (context, localeState) {
                return LocaleTile(
                  currentLocale: localeState.locale,
                  onChanged: context.read<LocaleCubit>().setLocale,
                );
              },
            ),
            if (sl<AppConfig>().isDev) ...[
              const Divider(),
              AppListTile(
                title: 'Debug Menu',
                subtitle: 'Feature flags & diagnostics',
                leading: const Icon(Icons.bug_report_outlined),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.debug),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
