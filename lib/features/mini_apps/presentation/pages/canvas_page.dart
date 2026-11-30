import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stac/stac.dart';

import 'package:app/core/di/injection_container.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/tokens/radius_tokens.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';
import 'package:app/core/utils/hex_color.dart';
import 'package:app/design_system/states/empty_state_widget.dart';
import 'package:app/design_system/templates/app_scaffold.dart';
import 'package:app/design_system/templates/page_gutter.dart';
import 'package:app/features/agent/presentation/pages/agent_chat_page.dart';
import 'package:app/features/mini_apps/domain/entities/mini_app.dart';
import 'package:app/features/mini_apps/presentation/bloc/canvas_cubit.dart';
import 'package:app/l10n/app_localizations.dart';

/// The home screen. It shows all mini apps as tiles and opens the agent.
class CanvasPage extends StatelessWidget {
  const CanvasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CanvasCubit>()..start(),
      child: const _CanvasView(),
    );
  }
}

class _CanvasView extends StatelessWidget {
  const _CanvasView();

  void _openChat(BuildContext context, [AgentLaunch launch = const AgentLaunch()]) {
    context.push(AppRoutes.chat, extra: launch);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<CanvasCubit, CanvasState>(
      builder: (context, state) {
        return AppScaffold(
          title: l10n.appTitle,
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: l10n.settings,
              onPressed: () => context.push(AppRoutes.settings),
            ),
          ],
          bottomNavigationBar: _AskBar(onTap: () => _openChat(context)),
          slivers: [
            if (!state.loaded)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.apps.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateWidget(
                  icon: Icons.dashboard_customize_outlined,
                  title: l10n.canvasEmptyTitle,
                  message: l10n.canvasEmptyMessage,
                  action: _Suggestions(
                    onPick: (prompt) => _openChat(
                      context,
                      AgentLaunch(prompt: prompt, send: true),
                    ),
                  ),
                ),
              )
            else ...[
              SliverPageGutter(
                sliver: SliverPadding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 104,
                      mainAxisSpacing: AppSpacing.lg,
                      crossAxisSpacing: AppSpacing.md,
                      childAspectRatio: 0.74,
                    ),
                    itemCount: state.apps.length,
                    itemBuilder: (context, index) =>
                        _AppTile(app: state.apps[index]),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: PageGutter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    child: _Suggestions(
                      onPick: (prompt) => _openChat(
                        context,
                        AgentLaunch(prompt: prompt, send: true),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({required this.app});

  final MiniApp app;

  Future<void> _showActions(BuildContext context) async {
    final cubit = context.read<CanvasCubit>();
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: const Text('Open'),
              onTap: () => Navigator.of(sheetContext).pop('open'),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: const Text('Edit with the agent'),
              onTap: () => Navigator.of(sheetContext).pop('edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete'),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'open':
        await context.push(AppRoutes.miniApp(app.id));
      case 'edit':
        await context.push(
          AppRoutes.chat,
          extra: AgentLaunch(appId: app.id, prompt: 'Change this app: '),
        );
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('Delete ${app.name}?'),
            content: const Text(
              'Canvas deletes the app and the data that only this app uses.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (ok ?? false) await cubit.delete(app.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFromHex(app.color);
    final textTheme = Theme.of(context).textTheme;
    final icon = Stac.fromJson(
          {'type': 'icon', 'icon': app.icon, 'size': 30, 'color': app.color},
          context,
        ) ??
        Icon(Icons.apps, size: 30, color: color);
    return Semantics(
      button: true,
      label: app.name,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () => context.push(AppRoutes.miniApp(app.id)),
        onLongPress: () => _showActions(context),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.lg + 4),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              alignment: Alignment.center,
              child: ExcludeSemantics(child: icon),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              app.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final suggestion in const [
          ('Expense tracker', 'Make an expense tracker with categories and a monthly total'),
          ('Habit tracker', 'Create a habit tracker for daily habits with a streak count'),
          ('Reading list', 'Build a reading list with a status for each book'),
          ('Workout log', 'Build a workout log with exercises, sets and reps'),
        ])
          ActionChip(
            avatar: const Icon(Icons.auto_awesome, size: 16),
            label: Text(suggestion.$1),
            onPressed: () => onPick(suggestion.$2),
          ),
      ],
    );
  }
}

/// The prompt bar at the bottom of the canvas. It opens the agent chat.
class _AskBar extends StatelessWidget {
  const _AskBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Material(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: scheme.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Ask Canvas to build an app…',
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
