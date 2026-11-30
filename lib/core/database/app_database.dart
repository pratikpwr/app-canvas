import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// ── Tables ───────────────────────────────────────────────────────────────────

/// One row for each mini app that the agent builds.
///
/// [specJson] holds the Stac screen, the bound collections and the derived
/// state values. See `MiniAppSpec` for the format.
@DataClassName('MiniAppRow')
class MiniApps extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get icon => text().withDefault(const Constant('apps'))();
  TextColumn get color => text().withDefault(const Constant('#4F46E5'))();
  TextColumn get specJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The schema of one collection in the shared data store.
///
/// A collection name is unique across all mini apps. Because of this, two mini
/// apps can read and write the same collection.
@DataClassName('CollectionRow')
class DataCollections extends Table {
  TextColumn get name => text()();

  /// The mini app that created the collection. Null for a shared collection.
  TextColumn get ownerAppId => text().nullable()();
  TextColumn get description => text().withDefault(const Constant(''))();

  /// JSON list of field definitions. See `FieldSpec`.
  TextColumn get fieldsJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {name};
}

/// One record in the shared data store. [dataJson] holds the field values.
@DataClassName('RecordRow')
@TableIndex(name: 'data_records_collection_idx', columns: {#collection})
class DataRecords extends Table {
  TextColumn get id => text()();
  TextColumn get collection => text()();
  TextColumn get dataJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The chat history with the in-app agent. [payloadJson] holds one
/// provider-neutral `ChatMessage`.
@DataClassName('ChatMessageRow')
class ChatMessages extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();
}

// ── Database ──────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [MiniApps, DataCollections, DataRecords, ChatMessages])
class AppDatabase extends _$AppDatabase {
  /// Give a custom [executor] in tests. Otherwise the database uses
  /// [driftDatabase], which selects the correct backend for native, web (WASM)
  /// and desktop.
  ///
  /// Web WASM setup: put `sqlite3.wasm` and `drift_worker.dart.js` in `web/`.
  /// Get them from github.com/simolus3/sqlite3.dart/releases.
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'canvas_db'));

  @override
  int get schemaVersion => 1;
}
