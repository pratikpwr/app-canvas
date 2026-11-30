import 'package:dartz/dartz.dart';

import 'package:app/core/error/failures.dart';
import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/entities/data_record.dart';
import 'package:app/features/data_store/domain/entities/record_query.dart';

/// The shared data store. All mini apps and the agent use this one store.
///
/// Each collection has a schema. Write methods check values against the
/// schema. They return a [ValidationFailure] if a value is not correct.
abstract interface class DataStoreRepository {
  // ── Collections ──────────────────────────────────────────────────────────

  Future<List<CollectionSchema>> listCollections();

  Stream<List<CollectionSchema>> watchCollections();

  Future<CollectionSchema?> getCollection(String name);

  /// Creates the collection, or replaces the schema of an existing one.
  /// Existing records stay as they are.
  Future<Either<Failure, CollectionSchema>> saveCollection(
    CollectionSchema schema,
  );

  /// Deletes the collection and all its records.
  Future<Either<Failure, Unit>> deleteCollection(String name);

  /// The number of records in each collection, by collection name.
  Future<Map<String, int>> countRecords();

  // ── Records ──────────────────────────────────────────────────────────────

  Future<Either<Failure, List<DataRecord>>> query(RecordQuery query);

  /// Emits all records of [collection] now and after each change. The newest
  /// record comes first.
  Stream<List<DataRecord>> watchRecords(String collection);

  Future<Either<Failure, List<DataRecord>>> insert(
    String collection,
    List<Map<String, dynamic>> values,
  );

  /// Changes the record with [id], or all records that match [filters].
  /// Returns the number of changed records.
  ///
  /// The call must give [id], or [filters], or [all] set to true. This rule
  /// stops a call with no target from changing all records.
  Future<Either<Failure, int>> update(
    String collection, {
    required Map<String, dynamic> values,
    String? id,
    List<RecordFilter> filters = const [],
    bool all = false,
  });

  /// Flips a boolean [field] of the record with [id].
  Future<Either<Failure, DataRecord>> toggle(
    String collection, {
    required String id,
    required String field,
  });

  /// Deletes the record with [id], or all records that match [filters].
  /// Returns the number of deleted records.
  ///
  /// The call must give [id], or [filters], or [all] set to true.
  Future<Either<Failure, int>> delete(
    String collection, {
    String? id,
    List<RecordFilter> filters = const [],
    bool all = false,
  });
}
