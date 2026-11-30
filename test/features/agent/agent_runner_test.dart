import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/database/app_database.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/entities/llm_settings.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';
import 'package:app/features/agent/domain/services/agent_runner.dart';
import 'package:app/features/agent/domain/services/agent_toolbox.dart';
import 'package:app/features/data_store/data/repositories/drift_data_store_repository.dart';
import 'package:app/features/mini_apps/data/repositories/drift_mini_app_repository.dart';
import 'package:app/features/mini_apps/data/samples/sample_apps.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

import '../../helpers/test_database.dart';

/// Returns the next prepared response for each call. Records the requests.
class _ScriptedClient implements LlmClient {
  _ScriptedClient(this._responses);

  final List<LlmResponse> _responses;
  final List<LlmRequest> requests = [];

  @override
  Future<LlmResponse> complete(
    LlmRequest request, {
    LlmCancelSignal? cancel,
  }) async {
    requests.add(request);
    return _responses.removeAt(0);
  }
}

void main() {
  late AppDatabase database;
  late DriftDataStoreRepository store;
  late DriftMiniAppRepository apps;
  late AgentToolbox toolbox;

  const settings = LlmSettings(
    provider: LlmProvider.anthropic,
    model: 'claude-sonnet-5-5',
    apiKey: 'test',
  );

  setUp(() {
    database = openTestDatabase();
    store = DriftDataStoreRepository(database: database);
    apps = DriftMiniAppRepository(database: database);
    toolbox = AgentToolbox(
      apps: apps,
      builder: MiniAppBuilder(apps: apps, store: store),
      store: store,
    );
  });

  tearDown(() => database.close());

  AgentRunner runnerFor(LlmClient client) => AgentRunner(
        clients: (_) => client,
        toolbox: toolbox,
        apps: apps,
        store: store,
      );

  test('creates an app through a tool call', () async {
    final client = _ScriptedClient([
      LlmResponse(
        stopReason: StopReason.toolUse,
        toolCalls: [
          ToolCall(id: 't1', name: 'create_app', arguments: sampleTodoApp),
        ],
      ),
      const LlmResponse(stopReason: StopReason.endTurn, text: 'Done.'),
    ]);

    final events = await runnerFor(client)
        .run(
          settings: settings,
          history: [ChatMessage.user('Build a to-do app')],
          approve: (_, __) async => true,
        )
        .toList();

    final messages = [
      for (final event in events)
        if (event is AgentMessage) event.message,
    ];
    expect(messages.map((m) => m.role), [
      ChatRole.assistant,
      ChatRole.tool,
      ChatRole.assistant,
    ]);
    final result = messages[1].toolResults.single;
    expect(result.isError, isFalse, reason: result.content);
    expect(result.appId, isNotNull);
    expect(await apps.getAll(), hasLength(1));
    expect(events.last, isA<AgentFinished>());

    // The second request has the tool result and the new app in the context.
    expect(client.requests.last.messages.last.role, ChatRole.tool);
    expect(client.requests.last.systemContext, contains('To-Do'));
  });

  test('skips a delete that the user does not approve', () async {
    await toolbox.execute(
      ToolCall(id: 'seed', name: 'create_app', arguments: sampleTodoApp),
    );
    final appId = (await apps.getAll()).single.id;
    final client = _ScriptedClient([
      LlmResponse(
        stopReason: StopReason.toolUse,
        toolCalls: [
          ToolCall(id: 't1', name: 'delete_app', arguments: {'app_id': appId}),
        ],
      ),
      const LlmResponse(stopReason: StopReason.endTurn, text: 'OK, kept.'),
    ]);
    String? question;

    final events = await runnerFor(client)
        .run(
          settings: settings,
          history: [ChatMessage.user('Delete my to-do app')],
          approve: (call, text) async {
            question = text;
            return false;
          },
        )
        .toList();

    expect(question, contains('To-Do'));
    final toolMessage = events
        .whereType<AgentMessage>()
        .map((e) => e.message)
        .firstWhere((m) => m.role == ChatRole.tool);
    expect(toolMessage.toolResults.single.isError, isTrue);
    expect(await apps.getById(appId), isNotNull);
  });

  test('reports a model error', () async {
    final runner = runnerFor(_FailingClient());

    final events = await runner
        .run(
          settings: settings,
          history: [ChatMessage.user('Hi')],
          approve: (_, __) async => true,
        )
        .toList();

    expect(events.single, isA<AgentFailed>());
  });

  test('trims history to start at a user message', () {
    final at = DateTime(2026);
    final history = [
      ChatMessage.user('one', at: at),
      ChatMessage(role: ChatRole.assistant, text: 'a', createdAt: at),
      ChatMessage(role: ChatRole.tool, createdAt: at),
      ChatMessage.user('two', at: at),
    ];
    final trimmed = AgentRunner.trimHistory(history, 3);
    expect(trimmed.first.text, 'two');
  });
}

class _FailingClient implements LlmClient {
  @override
  Future<LlmResponse> complete(
    LlmRequest request, {
    LlmCancelSignal? cancel,
  }) async =>
      throw const LlmException('No key', statusCode: 401);
}
