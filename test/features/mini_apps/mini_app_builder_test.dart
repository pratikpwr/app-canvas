import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/database/app_database.dart';
import 'package:app/features/data_store/data/repositories/drift_data_store_repository.dart';
import 'package:app/features/mini_apps/data/repositories/drift_mini_app_repository.dart';
import 'package:app/features/mini_apps/data/samples/sample_apps.dart';
import 'package:app/features/mini_apps/domain/services/draft_parser.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late DriftDataStoreRepository store;
  late DriftMiniAppRepository apps;
  late MiniAppBuilder builder;

  setUp(() {
    database = openTestDatabase();
    store = DriftDataStoreRepository(database: database);
    apps = DriftMiniAppRepository(database: database);
    builder = MiniAppBuilder(apps: apps, store: store);
  });

  tearDown(() => database.close());

  Future<String> createSample() async {
    final result = await builder.create(DraftParser.draft(sampleTodoApp));
    return result.fold(
      (failure) => throw StateError(failure.message),
      (built) => built.app.id,
    );
  }

  test('creates the sample app with its collection', () async {
    final id = await createSample();

    final app = await apps.getById(id);
    expect(app?.name, 'To-Do');
    expect(app?.spec.collections, ['tasks']);
    final tasks = await store.getCollection('tasks');
    expect(tasks?.ownerAppId, id);
  });

  test('rejects a second app that redefines a collection', () async {
    await createSample();
    final result = await builder.create(DraftParser.draft(sampleTodoApp));
    expect(
      result.fold((f) => f.message, (_) => ''),
      contains('already exists'),
    );
  });

  test('lists all problems in one failure', () async {
    final result = await builder.create(
      const MiniAppDraft(
        name: '',
        icon: 'Not An Icon',
        color: 'blue',
        screen: {'type': 'column'},
      ),
    );
    final message = result.fold((f) => f.message, (_) => '');
    expect(message, contains('4 problems'));
  });

  test('lets a new app use an existing collection', () async {
    await createSample();
    final result = await builder.create(
      const MiniAppDraft(
        name: 'Task count',
        icon: 'numbers',
        color: '#0F766E',
        uses: ['tasks'],
        derived: {'total': 'length(tasks)'},
        screen: {
          'type': 'scaffold',
          'body': {
            'type': 'observer',
            'child': {'type': 'text', 'data': '{{total}} tasks'},
          },
        },
      ),
    );
    expect(result.isRight(), isTrue);
  });

  test('updates the screen and keeps the collections', () async {
    final id = await createSample();
    final result = await builder.update(
      id,
      const MiniAppPatch(
        name: 'Tasks',
        screen: {
          'type': 'scaffold',
          'body': {'type': 'text', 'data': 'New screen'},
        },
      ),
    );
    final app = result.fold((f) => throw StateError(f.message), (b) => b.app);
    expect(app.name, 'Tasks');
    expect(app.spec.collections, ['tasks']);
    expect(app.spec.derived, isNotEmpty);
  });

  test('deletes the app and the data that only it uses', () async {
    final id = await createSample();
    await store.insert('tasks', [
      {'title': 'A'},
    ]);

    final result = await builder.delete(id);

    expect(result.getOrElse(() => const []), ['tasks']);
    expect(await apps.getById(id), isNull);
    expect(await store.getCollection('tasks'), isNull);
  });

  test('keeps data that another app uses', () async {
    final id = await createSample();
    await builder.create(
      const MiniAppDraft(
        name: 'Reader',
        icon: 'list',
        color: '#0F766E',
        uses: ['tasks'],
        screen: {
          'type': 'scaffold',
          'body': {'type': 'text', 'data': 'Hi'},
        },
      ),
    );

    final result = await builder.delete(id);

    expect(result.getOrElse(() => const ['x']), isEmpty);
    expect(await store.getCollection('tasks'), isNotNull);
  });
}
