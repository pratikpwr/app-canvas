import 'package:flutter/material.dart';

import 'package:app/core/theme/tokens/radius_tokens.dart';
import 'package:app/core/theme/tokens/spacing_tokens.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';

/// Shows one chat message. Assistant messages with only tool calls show
/// nothing. The tool results show the progress instead.
class ChatMessageView extends StatelessWidget {
  const ChatMessageView({
    required this.message,
    required this.onOpenApp,
    super.key,
  });

  final ChatMessage message;
  final ValueChanged<String> onOpenApp;

  @override
  Widget build(BuildContext context) {
    return switch (message.role) {
      ChatRole.user => _UserBubble(text: message.text),
      ChatRole.assistant => message.hasText
          ? _AssistantText(text: message.text)
          : const SizedBox.shrink(),
      ChatRole.tool => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final result in message.toolResults)
              ToolResultChip(result: result, onOpenApp: onOpenApp),
          ],
        ),
    };
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: SelectableText(
            text,
            style: TextStyle(color: scheme.onPrimaryContainer),
          ),
        ),
      ),
    );
  }
}

class _AssistantText extends StatelessWidget {
  const _AssistantText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: SelectableText(
        text,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}

/// A compact line for one tool result. A result for a mini app has an
/// "Open" button.
class ToolResultChip extends StatelessWidget {
  const ToolResultChip({
    required this.result,
    required this.onOpenApp,
    super.key,
  });

  final ToolResult result;
  final ValueChanged<String> onOpenApp;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final appId = result.appId;
    final label = result.summary.isEmpty ? result.name : result.summary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            result.isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 18,
            color: result.isError ? scheme.error : scheme.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (appId != null && !result.isError && result.name != 'open_app')
            TextButton(
              onPressed: () => onOpenApp(appId),
              child: const Text('Open'),
            ),
        ],
      ),
    );
  }
}

/// The text field and the send or stop button at the bottom of the chat.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    required this.controller,
    required this.isRunning,
    required this.onSend,
    required this.onStop,
    this.hintText = 'Describe an app, or ask about your data',
    super.key,
  });

  final TextEditingController controller;
  final bool isRunning;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: hintText,
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (isRunning)
              IconButton.filledTonal(
                tooltip: 'Stop',
                onPressed: onStop,
                icon: const Icon(Icons.stop_rounded),
              )
            else
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) => IconButton.filled(
                  tooltip: 'Send',
                  onPressed: value.text.trim().isEmpty ? null : onSend,
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
