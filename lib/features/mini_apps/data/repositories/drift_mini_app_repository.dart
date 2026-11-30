import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:app/core/database/app_database.dart';
import 'package:app/features/mini_apps/domain/entities/mini_app.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';

/// [MiniAppRepository] on top of the local Drift (SQLite) database.
class DriftMiniAppRepository implements MiniAppRepository {
  DriftMiniAppRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  @override
  Stream<List<MiniApp>> watchAll() {
    final query = _db.select(_db.miniApps)
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch().map((rows) => rows.map(_toEntity).toList());
  }

  @override
  Future<List<MiniApp>> getAll() async {
    final query = _db.select(_db.miniApps)
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return (await query.get()).map(_toEntity).toList();
  }

  @override
  Future<MiniApp?> getById(String id) async {
    final row = await (_db.select(_db.miniApps)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Stream<MiniApp?> watchById(String id) {
    return (_db.select(_db.miniApps)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _toEntity(row));
  }

  @override
  Future<void> save(MiniApp app) async {
    await _db.into(_db.miniApps).insertOnConflictUpdate(
          MiniAppsCompanion(
            id: Value(app.id),
            name: Value(app.name),
            description: Value(app.description),
            icon: Value(app.icon),
            color: Value(app.color),
            specJson: Value(jsonEncode(app.spec.toJson())),
            createdAt: Value(app.createdAt),
            updatedAt: Value(app.updatedAt),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.miniApps)..where((t) => t.id.equals(id))).go();
  }

  MiniApp _toEntity(MiniAppRow row) => MiniApp(
        id: row.id,
        name: row.name,
        description: row.description,
        icon: row.icon,
        color: row.color,
        spec: MiniAppSpec.fromJson(
          jsonDecode(row.specJson) as Map<String, dynamic>,
        ),
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );
}
