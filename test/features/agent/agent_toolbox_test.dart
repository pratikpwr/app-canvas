import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/database/app_database.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/services/agent_toolbox.dart';
import 'package:app/features/data_store/data/repositories/drift_data_store_repository.dart';
import 'package:app/features/mini_apps/data/repositories/drift_mini_app_repository.dart';
import 'package:app/features/mini_apps/data/samples/sample_apps.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late AgentToolbox toolbox;

  setUp(() async {
    database = openTestDatabase();
    final store = DriftDataStoreRepository(database: database);
    final apps = DriftMiniAppRepository(database: database);
    toolbox = AgentToolbox(
      apps: apps,
      builder: MiniAppBuilder(apps: apps, store: store),
      store: store,
    );
    await toolbox.execute(
      ToolCall(id: 'seed', name: 'create_app', arguments: sampleTodoApp),
    );
  });

  tearDown(() => database.close());

  Future<Map<String, dynamic>> run(
    String name, [
    Map<String, dynamic> arguments = const {},
  ]) async {
    final result = await toolbox.execute(
      ToolCall(id: name, name: name, arguments: arguments),
    );
    return jsonDecode(result.content) as Map<String, dynamic>;
  }

  test('every tool has a definition with an object schema', () {
    for (final tool in toolbox.definitions) {
      expect(tool.inputSchema['type'], 'object', reason: tool.name);
      expect(tool.description, isNotEmpty);
    }
    expect(toolbox.definitions.map((t) => t.name).toSet(), hasLength(12));
  });

  test('inserts and queries records', () async {
    final insert = await run('insert_records', {
      'collection': 'tasks',
      'records': [
        {'title': 'Buy milk'},
        {'title': 'Pay rent', 'done': true},
      ],
    });
    expect(insert['inserted'], 2);

    final query = await run('query_records', {
      'collection': 'tasks',
      'where': [
        {'field': 'done', 'op': 'eq', 'value': false},
      ],
    });
    expect(query['count'], 1);
    expect((query['records'] as List).single['title'], 'Buy milk');
  });

  test('returns errors as results, not exceptions', () async {
    final missing = await run('query_records', {'collection': 'nope'});
    expect(missing['ok'], isFalse);

    final badArgs = await run('insert_records', {'collection': 'tasks'});
    expect(badArgs['ok'], isFalse);

    final unknown = await run('fly_to_moon');
    expect(unknown['error'], contains('does not exist'));
  });

  test('asks approval for deletes and bulk updates only', () async {
    await run('insert_records', {
      'collection': 'tasks',
      'records': [
        {'title': 'A', 'done': true},
        {'title': 'B', 'done': true},
      ],
    });

    final delete = await toolbox.approvalQuestion(
      const ToolCall(
        id: '1',
        name: 'delete_records',
        arguments: {
          'collection': 'tasks',
          'where': [
            {'field': 'done', 'value': true},
          ],
        },
      ),
    );
    expect(delete, contains('2 records'));

    final singleUpdate = await toolbox.approvalQuestion(
      const ToolCall(
        id: '2',
        name: 'update_records',
        arguments: {'collection': 'tasks', 'id': 'x', 'values': <String, dynamic>{}},
      ),
    );
    expect(singleUpdate, isNull);

    final read = await toolbox.approvalQuestion(
      const ToolCall(id: '3', name: 'list_apps', arguments: {}),
    );
    expect(read, isNull);
  });

  test('lists collections with counts and owners', () async {
    final result = await run('list_collections');
    final tasks = (result['collections'] as List).single as Map;
    expect(tasks['name'], 'tasks');
    expect(tasks['ownerAppName'], 'To-Do');
    expect(tasks['recordCount'], 0);
  });
}
