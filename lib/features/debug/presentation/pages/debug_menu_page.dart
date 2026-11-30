import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/core/config/app_config.dart';
import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';
import 'package:app/design_system/atoms/app_text.dart';
import 'package:app/design_system/templates/app_scaffold.dart';
import 'package:app/features/debug/presentation/bloc/debug_menu_cubit.dart';

/// Dev-only screen that shows app diagnostics and lets developers toggle
/// feature flags at runtime for the current session.
///
/// Only reachable when [AppConfig.isDev] is true (enforced by the router).
class DebugMenuPage extends StatelessWidget {
  const DebugMenuPage({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Debug Menu',
      slivers: [
        SliverList.list(
          children: [
            const _SectionHeader('App Config'),
            _InfoTile(label: 'Flavor', value: config.flavor.name),
            _InfoTile(label: 'App Name', value: config.appName),
            _InfoTile(label: 'API Base URL', value: config.apiBaseUrl),
            _InfoTile(
              label: 'Sentry',
              value: config.enableSentry
                  ? 'enabled — ${config.sentryDsn.isEmpty ? 'no DSN configured' : 'DSN set'}'
                  : 'disabled',
            ),
            _InfoTile(
              label: 'Analytics',
              value: config.enableAnalytics ? 'enabled' : 'disabled',
            ),
            const Divider(height: 1),
            const _SectionHeader('Feature Flags'),
            const _SectionSubtitle(
              'Changes apply this session only and reset on restart.',
            ),
            ...FeatureFlag.values.map(
              (flag) => _FlagToggleTile(flag: flag),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ],
    );
  }
}

// ── Private sub-widgets ───────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: AppText.labelLarge(
        title,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

class _SectionSubtitle extends StatelessWidget {
  const _SectionSubtitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: AppText.bodyMedium(
        text,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label),
      subtitle: Text(
        value,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _FlagToggleTile extends StatelessWidget {
  const _FlagToggleTile({required this.flag});
  final FeatureFlag flag;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DebugMenuCubit, DebugMenuState>(
      buildWhen: (prev, curr) =>
          prev.flagOverrides[flag] != curr.flagOverrides[flag],
      builder: (context, state) => SwitchListTile(
        title: Text(flag.name),
        subtitle: Text(
          flag.remoteKey,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
        value: state.flagOverrides[flag] ?? flag.localDefault,
        onChanged: (_) => context.read<DebugMenuCubit>().toggleFlag(flag),
      ),
    );
  }
}
