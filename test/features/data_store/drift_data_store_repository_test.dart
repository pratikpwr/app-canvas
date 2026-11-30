import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/database/app_database.dart';
import 'package:app/core/error/failures.dart';
import 'package:app/features/data_store/data/repositories/drift_data_store_repository.dart';
import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/entities/field_spec.dart';
import 'package:app/features/data_store/domain/entities/record_query.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late DriftDataStoreRepository store;

  const tasks = CollectionSchema(
    name: 'tasks',
    fields: [
      FieldSpec(name: 'title', type: FieldType.text, required: true),
      FieldSpec(name: 'done', type: FieldType.boolean, defaultValue: false),
      FieldSpec(name: 'points', type: FieldType.number),
    ],
  );

  setUp(() async {
    database = openTestDatabase();
    store = DriftDataStoreRepository(database: database);
    await store.saveCollection(tasks);
  });

  tearDown(() => database.close());

  test('inserts and reads records', () async {
    final inserted = await store.insert('tasks', [
      {'title': 'Buy milk', 'points': '2'},
      {'title': 'Call mom', 'points': 5},
    ]);
    expect(inserted.isRight(), isTrue);

    final result = await store.query(const RecordQuery(collection: 'tasks'));
    final records = result.getOrElse(() => const []);
    expect(records, hasLength(2));
    expect(records.map((r) => r.data['done']), everyElement(false));
    expect(records.map((r) => r.data['points']), containsAll([2, 5]));
  });

  test('saves nothing if one record of a batch is wrong', () async {
    final result = await store.insert('tasks', [
      {'title': 'Good'},
      {'points': 3},
    ]);
    expect(result.isLeft(), isTrue);
    final records = (await store.query(const RecordQuery(collection: 'tasks')))
        .getOrElse(() => const []);
    expect(records, isEmpty);
  });

  test('filters, sorts and limits a query', () async {
    await store.insert('tasks', [
      {'title': 'A', 'points': 1},
      {'title': 'B', 'points': 3},
      {'title': 'C', 'points': 2},
    ]);
    final result = await store.query(
      const RecordQuery(
        collection: 'tasks',
        filters: [RecordFilter(field: 'points', op: FilterOp.gte, value: 2)],
        sortBy: 'points',
        descending: false,
        limit: 1,
      ),
    );
    final records = result.getOrElse(() => const []);
    expect(records.single.data['title'], 'C');
  });

  test('toggles a boolean field', () async {
    final inserted = (await store.insert('tasks', [
      {'title': 'A'},
    ]))
        .getOrElse(() => const []);
    final toggled = await store.toggle(
      'tasks',
      id: inserted.single.id,
      field: 'done',
    );
    expect(toggled.getOrElse(() => throw StateError('')).data['done'], isTrue);
  });

  test('updates and deletes by filter', () async {
    await store.insert('tasks', [
      {'title': 'A', 'done': true},
      {'title': 'B'},
    ]);
    const doneFilter = [RecordFilter(field: 'done', value: true)];
    final updated = await store.update(
      'tasks',
      values: {'points': 10},
      filters: doneFilter,
    );
    expect(updated.getOrElse(() => 0), 1);

    final deleted = await store.delete('tasks', filters: doneFilter);
    expect(deleted.getOrElse(() => 0), 1);
    final left = (await store.query(const RecordQuery(collection: 'tasks')))
        .getOrElse(() => const []);
    expect(left.single.data['title'], 'B');
  });

  test('needs a target for update and delete', () async {
    final update = await store.update('tasks', values: {'points': 1});
    final delete = await store.delete('tasks');
    expect(
      update.fold((f) => f, (_) => null),
      isA<ValidationFailure>(),
    );
    expect(
      delete.fold((f) => f, (_) => null),
      isA<ValidationFailure>(),
    );
  });

  test('reports a missing collection', () async {
    final result = await store.insert('nope', [
      {'a': 1},
    ]);
    expect(result.fold((f) => f, (_) => null), isA<NotFoundFailure>());
  });

  test('emits records after each change', () async {
    final stream = store.watchRecords('tasks');
    final expectation = expectLater(
      stream.map((records) => records.length),
      emitsInOrder([0, 1]),
    );
    await Future<void>.delayed(Duration.zero);
    await store.insert('tasks', [
      {'title': 'A'},
    ]);
    await expectation;
  });

  test('counts records by collection', () async {
    await store.insert('tasks', [
      {'title': 'A'},
      {'title': 'B'},
    ]);
    expect(await store.countRecords(), {'tasks': 2});
  });
}
