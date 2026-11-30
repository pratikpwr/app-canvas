import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';

import 'package:app/core/database/app_database.dart';
import 'package:app/core/error/failures.dart';
import 'package:app/core/utils/id_generator.dart';
import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/entities/data_record.dart';
import 'package:app/features/data_store/domain/entities/field_spec.dart';
import 'package:app/features/data_store/domain/entities/record_query.dart';
import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/data_store/domain/services/record_coercer.dart';
import 'package:app/features/data_store/domain/services/schema_checker.dart';

/// [DataStoreRepository] on top of the local Drift (SQLite) database.
///
/// Records keep their values as JSON text. The repository filters and sorts
/// records in Dart. This is fast enough for personal data sizes.
class DriftDataStoreRepository implements DataStoreRepository {
  DriftDataStoreRepository({
    required AppDatabase database,
    IdGenerator? ids,
    RecordCoercer coercer = const RecordCoercer(),
    DateTime Function()? clock,
  })  : _db = database,
        _ids = ids ?? IdGenerator(),
        _coercer = coercer,
        _checker = SchemaChecker(coercer: coercer),
        _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final IdGenerator _ids;
  final RecordCoercer _coercer;
  final SchemaChecker _checker;
  final DateTime Function() _clock;

  /// The maximum number of records that one insert call can add.
  static const maxBatch = 500;

  // ── Collections ──────────────────────────────────────────────────────────

  @override
  Future<List<CollectionSchema>> listCollections() async {
    final rows = await (_db.select(_db.dataCollections)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    return rows.map(_toSchema).toList();
  }

  @override
  Stream<List<CollectionSchema>> watchCollections() {
    return (_db.select(_db.dataCollections)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch()
        .map((rows) => rows.map(_toSchema).toList());
  }

  @override
  Future<CollectionSchema?> getCollection(String name) async {
    final row = await (_db.select(_db.dataCollections)
          ..where((t) => t.name.equals(name)))
        .getSingleOrNull();
    return row == null ? null : _toSchema(row);
  }

  @override
  Future<Either<Failure, CollectionSchema>> saveCollection(
    CollectionSchema schema,
  ) async {
    final error = _checker.check(schema);
    if (error != null) return Left(ValidationFailure(error));

    final existing = await (_db.select(_db.dataCollections)
          ..where((t) => t.name.equals(schema.name)))
        .getSingleOrNull();
    final now = _clock();
    await _db.into(_db.dataCollections).insertOnConflictUpdate(
          DataCollectionsCompanion(
            name: Value(schema.name),
            // Keep the first owner. A second mini app only shares the data.
            ownerAppId: Value(existing?.ownerAppId ?? schema.ownerAppId),
            description: Value(schema.description),
            fieldsJson: Value(
              jsonEncode([for (final field in schema.fields) field.toJson()]),
            ),
            createdAt: Value(existing?.createdAt ?? now),
            updatedAt: Value(now),
          ),
        );
    return Right(
      schema.copyWith(ownerAppId: existing?.ownerAppId ?? schema.ownerAppId),
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteCollection(String name) async {
    final schema = await getCollection(name);
    if (schema == null) return Left(_missing(name));
    await _db.transaction(() async {
      await (_db.delete(_db.dataRecords)
            ..where((r) => r.collection.equals(name)))
          .go();
      await (_db.delete(_db.dataCollections)..where((t) => t.name.equals(name)))
          .go();
    });
    return const Right(unit);
  }

  @override
  Future<Map<String, int>> countRecords() async {
    final collection = _db.dataRecords.collection;
    final count = _db.dataRecords.id.count();
    final rows = await (_db.selectOnly(_db.dataRecords)
          ..addColumns([collection, count])
          ..groupBy([collection]))
        .get();
    return {
      for (final row in rows)
        if (row.read(collection) != null)
          row.read(collection)!: row.read(count) ?? 0,
    };
  }

  // ── Records ──────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<DataRecord>>> query(RecordQuery query) async {
    final schema = await getCollection(query.collection);
    if (schema == null) return Left(_missing(query.collection));
    final records = await _recordsOf(query.collection);
    return Right(query.apply(records));
  }

  @override
  Stream<List<DataRecord>> watchRecords(String collection) {
    return (_db.select(_db.dataRecords)
          ..where((r) => r.collection.equals(collection))
          ..orderBy([
            (r) => OrderingTerm.desc(r.createdAt),
            (r) => OrderingTerm.desc(r.id),
          ]))
        .watch()
        .map((rows) => rows.map(_toRecord).toList());
  }

  @override
  Future<Either<Failure, List<DataRecord>>> insert(
    String collection,
    List<Map<String, dynamic>> values,
  ) async {
    final schema = await getCollection(collection);
    if (schema == null) return Left(_missing(collection));
    if (values.isEmpty) {
      return const Left(ValidationFailure('Give at least one record.'));
    }
    if (values.length > maxBatch) {
      return const Left(
        ValidationFailure('Insert $maxBatch records or fewer in one call.'),
      );
    }

    // Check all records first. Then no record is saved if one is wrong.
    final clean = <Map<String, Object?>>[];
    for (var i = 0; i < values.length; i++) {
      final result = _coercer.coerce(schema, values[i], forInsert: true);
      final failure = result.fold<ValidationFailure?>((f) => f, (_) => null);
      if (failure != null) {
        final prefix = values.length > 1 ? 'Record ${i + 1}: ' : '';
        return Left(ValidationFailure('$prefix${failure.message}'));
      }
      clean.add(result.getOrElse(() => const {}));
    }

    final now = _clock();
    final created = [
      for (final data in clean)
        DataRecord(
          id: _ids.next(),
          collection: collection,
          data: data,
          createdAt: now,
          updatedAt: now,
        ),
    ];
    await _db.batch((batch) {
      batch.insertAll(_db.dataRecords, [
        for (final record in created)
          DataRecordsCompanion.insert(
            id: record.id,
            collection: collection,
            dataJson: jsonEncode(record.data),
            createdAt: now,
            updatedAt: now,
          ),
      ]);
    });
    return Right(created);
  }

  @override
  Future<Either<Failure, int>> update(
    String collection, {
    required Map<String, dynamic> values,
    String? id,
    List<RecordFilter> filters = const [],
    bool all = false,
  }) async {
    final schema = await getCollection(collection);
    if (schema == null) return Left(_missing(collection));
    final targetError = _checkTarget(id, filters, all);
    if (targetError != null) return Left(targetError);

    final result = _coercer.coerce(schema, values, forInsert: false);
    final failure = result.fold<ValidationFailure?>((f) => f, (_) => null);
    if (failure != null) return Left(failure);
    final changes = result.getOrElse(() => const {});
    if (changes.isEmpty) {
      return const Left(ValidationFailure('Give at least one value to change.'));
    }

    final targets = await _targets(collection, id: id, filters: filters);
    if (id != null && targets.isEmpty) {
      return Left(NotFoundFailure('No record "$id" in "$collection".'));
    }
    final now = _clock();
    await _db.transaction(() async {
      for (final record in targets) {
        await (_db.update(_db.dataRecords)
              ..where((r) => r.id.equals(record.id)))
            .write(
          DataRecordsCompanion(
            dataJson: Value(jsonEncode({...record.data, ...changes})),
            updatedAt: Value(now),
          ),
        );
      }
    });
    return Right(targets.length);
  }

  @override
  Future<Either<Failure, DataRecord>> toggle(
    String collection, {
    required String id,
    required String field,
  }) async {
    final schema = await getCollection(collection);
    if (schema == null) return Left(_missing(collection));
    final spec = schema.field(field);
    if (spec == null || spec.type != FieldType.boolean) {
      return Left(
        ValidationFailure(
          'Field "$field" in "$collection" is not a boolean field.',
        ),
      );
    }
    final targets = await _targets(collection, id: id);
    if (targets.isEmpty) {
      return Left(NotFoundFailure('No record "$id" in "$collection".'));
    }
    final record = targets.first;
    final now = _clock();
    final data = {...record.data, field: record.data[field] != true};
    await (_db.update(_db.dataRecords)..where((r) => r.id.equals(id))).write(
      DataRecordsCompanion(
        dataJson: Value(jsonEncode(data)),
        updatedAt: Value(now),
      ),
    );
    return Right(
      DataRecord(
        id: record.id,
        collection: collection,
        data: data,
        createdAt: record.createdAt,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<Either<Failure, int>> delete(
    String collection, {
    String? id,
    List<RecordFilter> filters = const [],
    bool all = false,
  }) async {
    final schema = await getCollection(collection);
    if (schema == null) return Left(_missing(collection));
    final targetError = _checkTarget(id, filters, all);
    if (targetError != null) return Left(targetError);

    final targets = await _targets(collection, id: id, filters: filters);
    if (targets.isEmpty) return const Right(0);
    final ids = [for (final record in targets) record.id];
    final deleted = await (_db.delete(_db.dataRecords)
          ..where((r) => r.collection.equals(collection) & r.id.isIn(ids)))
        .go();
    return Right(deleted);
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Future<List<DataRecord>> _recordsOf(String collection) async {
    final rows = await (_db.select(_db.dataRecords)
          ..where((r) => r.collection.equals(collection)))
        .get();
    return rows.map(_toRecord).toList();
  }

  Future<List<DataRecord>> _targets(
    String collection, {
    String? id,
    List<RecordFilter> filters = const [],
  }) async {
    if (id != null) {
      final row = await (_db.select(_db.dataRecords)
            ..where((r) => r.collection.equals(collection) & r.id.equals(id)))
          .getSingleOrNull();
      if (row == null) return const [];
      final record = _toRecord(row);
      return filters.every((f) => f.matches(record)) ? [record] : const [];
    }
    final records = await _recordsOf(collection);
    return [
      for (final record in records)
        if (filters.every((f) => f.matches(record))) record,
    ];
  }

  ValidationFailure? _checkTarget(
    String? id,
    List<RecordFilter> filters,
    bool all,
  ) {
    if (id != null || filters.isNotEmpty || all) return null;
    return const ValidationFailure(
      'Give an "id", or "where" filters, or set "all" to true.',
    );
  }

  NotFoundFailure _missing(String collection) => NotFoundFailure(
        'Collection "$collection" does not exist. '
        'Create it first, or check the name.',
      );

  CollectionSchema _toSchema(CollectionRow row) {
    final fields = jsonDecode(row.fieldsJson) as List<dynamic>;
    return CollectionSchema(
      name: row.name,
      description: row.description,
      ownerAppId: row.ownerAppId,
      fields: [
        for (final field in fields)
          FieldSpec.fromJson(Map<String, dynamic>.from(field as Map)),
      ],
    );
  }

  DataRecord _toRecord(RecordRow row) {
    final decoded = jsonDecode(row.dataJson);
    return DataRecord(
      id: row.id,
      collection: row.collection,
      data: decoded is Map ? Map<String, Object?>.from(decoded) : const {},
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
