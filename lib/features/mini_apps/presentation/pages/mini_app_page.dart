import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stac/stac.dart';

import 'package:app/core/di/injection_container.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';
import 'package:app/core/utils/hex_color.dart';
import 'package:app/design_system/states/empty_state_widget.dart';
import 'package:app/design_system/states/loading_state_widget.dart';
import 'package:app/features/agent/presentation/pages/agent_chat_page.dart';
import 'package:app/features/mini_apps/domain/entities/mini_app.dart';
import 'package:app/features/mini_apps/presentation/bloc/mini_app_cubit.dart';
import 'package:app/features/mini_apps/presentation/runtime/mini_app_session.dart';
import 'package:app/features/mini_apps/presentation/runtime/mini_app_state_binder.dart';

/// Runs one mini app: it binds the data to Stac state and renders the
/// Stac screen.
class MiniAppPage extends StatelessWidget {
  const MiniAppPage({required this.appId, super.key});

  final String appId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MiniAppCubit(
        appId: appId,
        repository: sl(),
        builder: sl(),
      )..start(),
      child: _MiniAppView(appId: appId),
    );
  }
}

class _MiniAppView extends StatefulWidget {
  const _MiniAppView({required this.appId});

  final String appId;

  @override
  State<_MiniAppView> createState() => _MiniAppViewState();
}

class _MiniAppViewState extends State<_MiniAppView> {
  final MiniAppStateBinder _binder = MiniAppStateBinder(store: sl());
  final MiniAppSession _session = sl();
  MiniAppSpec? _boundSpec;

  @override
  void initState() {
    super.initState();
    _session.opened(widget.appId);
  }

  @override
  void dispose() {
    _session.closed(widget.appId);
    _binder.dispose();
    super.dispose();
  }

  void _askAgent({String? prompt, bool send = false}) {
    context.push(
      AppRoutes.chat,
      extra: AgentLaunch(appId: widget.appId, prompt: prompt, send: send),
    );
  }

  Future<void> _delete(MiniApp app) async {
    final cubit = context.read<MiniAppCubit>();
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
    if (!(ok ?? false)) return;
    final deleted = await cubit.delete();
    if (deleted && mounted) context.pop();
  }

  void _showJson(MiniApp app) {
    final json = const JsonEncoder.withIndent('  ').convert(app.spec.toJson());
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, controller) => SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: SelectableText(
            json,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MiniAppCubit, MiniAppState>(
      listener: (context, state) {
        if (state is MiniAppReady && state.app.spec != _boundSpec) {
          _boundSpec = state.app.spec;
          _binder.bind(state.app);
        }
      },
      builder: (context, state) => switch (state) {
        MiniAppLoading() => Scaffold(
            appBar: AppBar(),
            body: const LoadingStateWidget(),
          ),
        MiniAppMissing() => Scaffold(
            appBar: AppBar(),
            body: const EmptyStateWidget(
              icon: Icons.apps_outage,
              title: 'This mini app does not exist',
              message: 'Someone deleted it.',
            ),
          ),
        MiniAppReady(:final app) => _buildApp(context, app),
      },
    );
  }

  Widget _buildApp(BuildContext context, MiniApp app) {
    final base = Theme.of(context);
    final theme = base.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: colorFromHex(app.color),
        brightness: base.brightness,
      ),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.name),
          actions: [
            IconButton(
              tooltip: 'Ask the agent',
              onPressed: _askAgent,
              icon: const Icon(Icons.auto_awesome),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    _askAgent(prompt: 'Change this app: ');
                  case 'json':
                    _showJson(app);
                  case 'delete':
                    _delete(app);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit with the agent')),
                PopupMenuItem(value: 'json', child: Text('Show the JSON')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
        body: ValueListenableBuilder<bool>(
          valueListenable: _binder.ready,
          builder: (context, ready, _) {
            if (!ready) return const LoadingStateWidget();
            return KeyedSubtree(
              key: ValueKey(app.updatedAt),
              child: Builder(
                builder: (context) =>
                    Stac.fromJson(app.spec.screen, context) ??
                    _RenderError(
                      onFix: () => _askAgent(
                        prompt: 'The screen of this app does not render. '
                            'Read the app, find the problem and fix the '
                            'screen JSON.',
                        send: true,
                      ),
                    ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RenderError extends StatelessWidget {
  const _RenderError({required this.onFix});

  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.broken_image_outlined,
      title: 'This screen does not render',
      message: 'The screen JSON has a problem.',
      action: FilledButton.icon(
        onPressed: onFix,
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Ask the agent to fix it'),
      ),
    );
  }
}
