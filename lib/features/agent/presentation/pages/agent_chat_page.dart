import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:app/core/di/injection_container.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';
import 'package:app/features/agent/presentation/bloc/agent_chat_cubit.dart';
import 'package:app/features/agent/presentation/widgets/chat_widgets.dart';
import 'package:app/features/mini_apps/domain/entities/mini_app.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';

/// How a screen opens the agent chat.
class AgentLaunch {
  const AgentLaunch({this.prompt, this.appId, this.send = false});

  /// Text for the input field, or the message to send if [send] is true.
  final String? prompt;

  /// The mini app that the user had open.
  final String? appId;
  final bool send;
}

/// Example requests for an empty chat.
const List<String> agentSuggestions = [
  'Build a to-do list with due dates',
  'Make an expense tracker with categories and a monthly total',
  'Create a habit tracker for daily habits',
  'Build a reading list with a status for each book',
];

class AgentChatPage extends StatelessWidget {
  const AgentChatPage({this.launch = const AgentLaunch(), super.key});

  final AgentLaunch launch;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AgentChatCubit>(),
      child: _AgentChatView(launch: launch),
    );
  }
}

class _AgentChatView extends StatefulWidget {
  const _AgentChatView({required this.launch});

  final AgentLaunch launch;

  @override
  State<_AgentChatView> createState() => _AgentChatViewState();
}

class _AgentChatViewState extends State<_AgentChatView> {
  late final TextEditingController _input;
  MiniApp? _focusedApp;

  @override
  void initState() {
    super.initState();
    final launch = widget.launch;
    _input = TextEditingController(text: launch.send ? '' : launch.prompt ?? '');
    _start();
  }

  Future<void> _start() async {
    final cubit = context.read<AgentChatCubit>();
    final appId = widget.launch.appId;
    if (appId != null) {
      final app = await sl<MiniAppRepository>().getById(appId);
      if (mounted) setState(() => _focusedApp = app);
    }
    await cubit.load();
    final prompt = widget.launch.prompt;
    if (widget.launch.send && prompt != null && mounted) {
      await cubit.send(prompt, appId: appId);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    context.read<AgentChatCubit>().send(text, appId: _focusedApp?.id);
  }

  Future<void> _openSettings() async {
    final cubit = context.read<AgentChatCubit>();
    await context.push(AppRoutes.aiSettings);
    await cubit.refreshSettings();
  }

  Future<void> _confirmClear() async {
    final cubit = context.read<AgentChatCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start a new chat?'),
        content: const Text(
          'The chat history goes away. Your mini apps and data stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('New chat'),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.clear();
  }

  Future<void> _showApproval(PendingApproval approval) async {
    final cubit = context.read<AgentChatCubit>();
    final approved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.shield_outlined),
        title: const Text('Allow this action?'),
        content: Text(approval.question),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text("Don't allow"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    cubit.answerApproval(approved: approved ?? false);
  }

  void _openApp(String appId) => context.push(AppRoutes.miniApp(appId));

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AgentChatCubit, AgentChatState>(
      listenWhen: (previous, current) =>
          (current.approval != null &&
              previous.approval != current.approval) ||
          (current.openApp != null && previous.openApp != current.openApp),
      listener: (context, state) {
        final approval = state.approval;
        if (approval != null) _showApproval(approval);
        final open = state.openApp;
        if (open != null) _openApp(open.appId);
      },
      builder: (context, state) {
        final textTheme = Theme.of(context).textTheme;
        final settings = state.settings;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Agent'),
                if (settings != null && settings.isConfigured)
                  Text(settings.model, style: textTheme.labelSmall),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'New chat',
                onPressed: state.messages.isEmpty ? null : _confirmClear,
                icon: const Icon(Icons.add_comment_outlined),
              ),
              IconButton(
                tooltip: 'AI settings',
                onPressed: _openSettings,
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
          body: Column(
            children: [
              if (state.needsSetup)
                _SetupBanner(onOpenSettings: _openSettings),
              if (_focusedApp != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Chip(
                    avatar: const Icon(Icons.apps, size: 18),
                    label: Text('About ${_focusedApp!.name}'),
                    onDeleted: () => setState(() => _focusedApp = null),
                  ),
                ),
              Expanded(
                child: !state.loaded
                    ? const Center(child: CircularProgressIndicator())
                    : state.messages.isEmpty
                        ? _EmptyChat(
                            onPick: (text) {
                              _input.text = text;
                              _send();
                            },
                          )
                        : ListView.builder(
                            reverse: true,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.sm,
                            ),
                            itemCount: state.messages.length,
                            itemBuilder: (context, index) => ChatMessageView(
                              message: state
                                  .messages[state.messages.length - 1 - index],
                              onOpenApp: _openApp,
                            ),
                          ),
              ),
              if (state.activity != null)
                _StatusLine(text: state.activity!, busy: true),
              if (!state.isRunning && state.note != null)
                _StatusLine(text: state.note!, busy: false),
              if (state.error != null)
                _ErrorBanner(
                  message: state.error!,
                  onClose: context.read<AgentChatCubit>().dismissError,
                ),
              ChatComposer(
                controller: _input,
                isRunning: state.isRunning,
                onSend: _send,
                onStop: context.read<AgentChatCubit>().stop,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        Icon(Icons.auto_awesome, size: 40, color: scheme.primary),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'What do you want to build?',
          style: textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Describe a mini app. The agent builds it on your canvas. '
          'You can also ask about the data in your apps.',
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final suggestion in agentSuggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: OutlinedButton(
              onPressed: () => onPick(suggestion),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(AppSpacing.md),
              ),
              child: Text(suggestion),
            ),
          ),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.text, required this.busy});

  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          if (busy)
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(Icons.info_outline, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              busy ? '$text…' : text,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      padding: const EdgeInsets.only(left: AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
          IconButton(
            tooltip: 'Close',
            onPressed: onClose,
            icon: Icon(Icons.close, color: scheme.onErrorContainer),
          ),
        ],
      ),
    );
  }
}

class _SetupBanner extends StatelessWidget {
  const _SetupBanner({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(AppSpacing.md),
      child: ListTile(
        leading: const Icon(Icons.key_outlined),
        title: const Text('Connect a model'),
        subtitle: const Text(
          'Add a Claude, OpenAI or Gemini API key. The key stays on this '
          'device.',
        ),
        trailing: FilledButton(
          onPressed: onOpenSettings,
          child: const Text('Set up'),
        ),
      ),
    );
  }
}
