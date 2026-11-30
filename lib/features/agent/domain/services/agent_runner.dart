import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/entities/llm_settings.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';
import 'package:app/features/agent/domain/services/agent_toolbox.dart';
import 'package:app/features/agent/domain/services/system_prompt_builder.dart';
import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';

/// An event of one agent run.
sealed class AgentEvent {
  const AgentEvent();
}

/// A new message for the chat: an assistant reply or tool results.
final class AgentMessage extends AgentEvent {
  const AgentMessage(this.message);

  final ChatMessage message;
}

/// A tool call started. [label] is a short text for the screen.
final class AgentToolStarted extends AgentEvent {
  const AgentToolStarted(this.call, this.label);

  final ToolCall call;
  final String label;
}

/// The run ended. [note] tells the user why, if the end is not normal.
final class AgentFinished extends AgentEvent {
  const AgentFinished({this.note});

  final String? note;
}

/// The run failed. [message] is safe to show.
final class AgentFailed extends AgentEvent {
  const AgentFailed(this.message);

  final String message;
}

/// Asks the user to approve a tool call. Returns true if the user agrees.
typedef ApprovalCallback = Future<bool> Function(ToolCall call, String question);

/// Makes the model client for the settings.
typedef LlmClientBuilder = LlmClient Function(LlmSettings settings);

/// Runs the agent loop: call the model, run the tools it asks for, send the
/// results back, and repeat until the model gives a final answer.
class AgentRunner {
  AgentRunner({
    required LlmClientBuilder clients,
    required AgentToolbox toolbox,
    required MiniAppRepository apps,
    required DataStoreRepository store,
    SystemPromptBuilder prompts = const SystemPromptBuilder(),
    DateTime Function()? clock,
    this.maxSteps = 16,
    this.historyLimit = 40,
  })  : _clients = clients,
        _toolbox = toolbox,
        _apps = apps,
        _store = store,
        _prompts = prompts,
        _clock = clock ?? DateTime.now;

  final LlmClientBuilder _clients;
  final AgentToolbox _toolbox;
  final MiniAppRepository _apps;
  final DataStoreRepository _store;
  final SystemPromptBuilder _prompts;
  final DateTime Function() _clock;

  /// The maximum number of model calls in one run.
  final int maxSteps;

  /// The maximum number of earlier messages that a request sends.
  final int historyLimit;

  /// Runs the agent on [history]. The last message of [history] is the new
  /// user message.
  Stream<AgentEvent> run({
    required LlmSettings settings,
    required List<ChatMessage> history,
    required ApprovalCallback approve,
    String? focusedAppId,
    LlmCancelSignal? cancel,
  }) async* {
    final client = _clients(settings);
    final conversation = trimHistory(history, historyLimit);

    for (var step = 0; step < maxSteps; step++) {
      if (cancel?.isCancelled ?? false) {
        yield const AgentFinished(note: 'Stopped.');
        return;
      }

      LlmResponse? response;
      String? failure;
      try {
        response = await client.complete(
          LlmRequest(
            model: settings.model,
            systemPrompt: _prompts.staticPrompt,
            systemContext: await _context(focusedAppId),
            messages: List.unmodifiable(conversation),
            tools: _toolbox.definitions,
            maxTokens: settings.maxTokens,
          ),
          cancel: cancel,
        );
      } on LlmException catch (e) {
        failure = e.message;
      }
      if (response == null) {
        if (cancel?.isCancelled ?? false) {
          yield const AgentFinished(note: 'Stopped.');
        } else {
          yield AgentFailed(failure ?? 'The model did not answer.');
        }
        return;
      }

      final assistant = ChatMessage(
        role: ChatRole.assistant,
        text: response.text,
        toolCalls: response.toolCalls,
        raw: response.raw,
        createdAt: _clock(),
      );
      conversation.add(assistant);
      yield AgentMessage(assistant);

      if (response.toolCalls.isEmpty) {
        yield AgentFinished(note: _noteFor(response.stopReason));
        return;
      }

      // Each tool call needs a result, also after a stop. Else the next
      // request is not valid.
      final results = <ToolResult>[];
      for (final call in response.toolCalls) {
        if (cancel?.isCancelled ?? false) {
          results.add(_skipped(call, 'The user stopped the run.'));
          continue;
        }
        final question = await _toolbox.approvalQuestion(call);
        if (question != null && !await approve(call, question)) {
          results.add(_skipped(call, 'The user did not approve this action.'));
          continue;
        }
        yield AgentToolStarted(call, labelFor(call));
        results.add(await _toolbox.execute(call));
      }

      final toolMessage = ChatMessage(
        role: ChatRole.tool,
        toolResults: results,
        createdAt: _clock(),
      );
      conversation.add(toolMessage);
      yield AgentMessage(toolMessage);
    }

    yield AgentFinished(
      note: 'The agent stopped after $maxSteps steps. '
          'Send "continue" to let it go on.',
    );
  }

  /// Returns the last [limit] messages of [history]. The result starts with a
  /// user message that has text, so it never starts with a tool result.
  static List<ChatMessage> trimHistory(List<ChatMessage> history, int limit) {
    var start = history.length > limit ? history.length - limit : 0;
    while (start < history.length &&
        !(history[start].role == ChatRole.user && history[start].hasText)) {
      start++;
    }
    if (start >= history.length) return [...history];
    return history.sublist(start);
  }

  /// A short text that tells what [call] does.
  static String labelFor(ToolCall call) {
    final args = call.arguments;
    return switch (call.name) {
      'create_app' => 'Building ${args['name'] ?? 'the app'}',
      'update_app' => 'Updating the app',
      'delete_app' => 'Deleting the app',
      'get_app' || 'list_apps' => 'Reading apps',
      'open_app' => 'Opening the app',
      'list_collections' => 'Reading collections',
      'save_collection' => 'Saving collection ${args['name'] ?? ''}'.trim(),
      'query_records' => 'Reading ${args['collection'] ?? 'records'}',
      'insert_records' => 'Adding to ${args['collection'] ?? 'records'}',
      'update_records' => 'Changing ${args['collection'] ?? 'records'}',
      'delete_records' => 'Deleting from ${args['collection'] ?? 'records'}',
      _ => 'Running ${call.name}',
    };
  }

  Future<String> _context(String? focusedAppId) async {
    final apps = await _apps.getAll();
    final focused = focusedAppId == null
        ? null
        : apps.where((app) => app.id == focusedAppId).firstOrNull;
    return _prompts.context(
      now: _clock(),
      apps: apps,
      collections: await _store.listCollections(),
      recordCounts: await _store.countRecords(),
      focusedApp: focused,
    );
  }

  static ToolResult _skipped(ToolCall call, String reason) => ToolResult(
        callId: call.id,
        name: call.name,
        content: '{"ok": false, "error": "$reason"}',
        isError: true,
        summary: reason,
      );

  static String? _noteFor(StopReason reason) => switch (reason) {
        StopReason.maxTokens =>
          'The answer was cut because it was too long. Ask again with a '
              'smaller request.',
        StopReason.refusal => 'The model declined this request.',
        _ => null,
      };
}
