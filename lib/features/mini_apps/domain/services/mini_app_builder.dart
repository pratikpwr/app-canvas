import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:app/core/error/failures.dart';
import 'package:app/core/utils/id_generator.dart';
import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/data_store/domain/services/schema_checker.dart';
import 'package:app/features/mini_apps/domain/entities/mini_app.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';
import 'package:app/features/mini_apps/domain/services/spec_validator.dart';

/// The input to create a mini app.
final class MiniAppDraft extends Equatable {
  const MiniAppDraft({
    required this.name,
    required this.screen,
    this.description = '',
    this.icon = 'apps',
    this.color = '#4F46E5',
    this.newCollections = const [],
    this.uses = const [],
    this.derived = const {},
    this.initialState = const {},
  });

  final String name;
  final String description;
  final String icon;
  final String color;
  final Map<String, dynamic> screen;

  /// Collections that the mini app creates and owns.
  final List<CollectionSchema> newCollections;

  /// Existing collections that the mini app also reads and writes.
  final List<String> uses;
  final Map<String, String> derived;
  final Map<String, dynamic> initialState;

  @override
  List<Object?> get props => [
        name,
        description,
        icon,
        color,
        screen,
        newCollections,
        uses,
        derived,
        initialState,
      ];
}

/// The input to change a mini app. A null value keeps the current value.
final class MiniAppPatch extends Equatable {
  const MiniAppPatch({
    this.name,
    this.description,
    this.icon,
    this.color,
    this.screen,
    this.newCollections = const [],
    this.uses,
    this.derived,
    this.initialState,
  });

  final String? name;
  final String? description;
  final String? icon;
  final String? color;
  final Map<String, dynamic>? screen;

  /// Collections to create, or owned collections to give a new schema.
  final List<CollectionSchema> newCollections;

  /// If not null, replaces the list of existing collections that the mini
  /// app reads but does not own.
  final List<String>? uses;
  final Map<String, String>? derived;
  final Map<String, dynamic>? initialState;

  @override
  List<Object?> get props => [
        name,
        description,
        icon,
        color,
        screen,
        newCollections,
        uses,
        derived,
        initialState,
      ];
}

/// The result of a create or an update.
final class BuildResult extends Equatable {
  const BuildResult({required this.app, this.warnings = const []});

  final MiniApp app;

  /// Problems that did not stop the save.
  final List<String> warnings;

  @override
  List<Object?> get props => [app, warnings];
}

/// Creates, changes and deletes mini apps together with their collections.
///
/// The builder checks the full input before it saves anything. If one part is
/// wrong, it returns a [ValidationFailure] that lists all problems.
class MiniAppBuilder {
  MiniAppBuilder({
    required MiniAppRepository apps,
    required DataStoreRepository store,
    SpecValidator validator = const SpecValidator(),
    SchemaChecker schemaChecker = const SchemaChecker(),
    IdGenerator? ids,
    DateTime Function()? clock,
  })  : _apps = apps,
        _store = store,
        _validator = validator,
        _schemaChecker = schemaChecker,
        _ids = ids ?? IdGenerator(),
        _clock = clock ?? DateTime.now;

  final MiniAppRepository _apps;
  final DataStoreRepository _store;
  final SpecValidator _validator;
  final SchemaChecker _schemaChecker;
  final IdGenerator _ids;
  final DateTime Function() _clock;

  static final RegExp _hexColor = RegExp(r'^#[0-9a-fA-F]{6}$');
  static final RegExp _iconName = RegExp(r'^[a-z0-9_]{1,60}$');

  Future<Either<Failure, BuildResult>> create(MiniAppDraft draft) async {
    final errors = <String>[];
    _checkLook(
      errors,
      name: draft.name,
      icon: draft.icon,
      color: draft.color,
    );

    final existing = {
      for (final schema in await _store.listCollections()) schema.name: schema,
    };
    final newNames = <String>{};
    for (final schema in draft.newCollections) {
      final error = _schemaChecker.check(schema);
      if (error != null) errors.add(error);
      if (!newNames.add(schema.name)) {
        errors.add('Collection "${schema.name}" is in the list two times.');
      }
      if (existing.containsKey(schema.name)) {
        errors.add('Collection "${schema.name}" already exists. '
            'Put its name in "uses" to share it, or choose a new name.');
      }
    }
    for (final name in draft.uses) {
      if (!existing.containsKey(name) && !newNames.contains(name)) {
        errors.add('Collection "$name" in "uses" does not exist.');
      }
    }

    final bound = {...newNames, ...draft.uses};
    final report = _checkSpec(
      errors,
      screen: draft.screen,
      bound: bound,
      derived: draft.derived,
      initialState: draft.initialState,
      allCollections: {...existing.keys, ...newNames},
    );
    if (errors.isNotEmpty) return Left(_failure(errors));

    final id = _ids.next();
    for (final schema in draft.newCollections) {
      final saved = await _store.saveCollection(
        CollectionSchema(
          name: schema.name,
          description: schema.description,
          fields: schema.fields,
          ownerAppId: id,
        ),
      );
      final failure = saved.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
    }

    final now = _clock();
    final app = MiniApp(
      id: id,
      name: draft.name.trim(),
      description: draft.description.trim(),
      icon: draft.icon,
      color: draft.color,
      spec: MiniAppSpec(
        screen: report.screen,
        collections: bound.toList(),
        derived: draft.derived,
        initialState: draft.initialState,
      ),
      createdAt: now,
      updatedAt: now,
    );
    await _apps.save(app);
    return Right(BuildResult(app: app, warnings: report.warnings));
  }

  Future<Either<Failure, BuildResult>> update(
    String id,
    MiniAppPatch patch,
  ) async {
    final current = await _apps.getById(id);
    if (current == null) {
      return Left(NotFoundFailure('Mini app "$id" does not exist.'));
    }
    final errors = <String>[];
    final name = patch.name ?? current.name;
    final icon = patch.icon ?? current.icon;
    final color = patch.color ?? current.color;
    _checkLook(errors, name: name, icon: icon, color: color);

    final existing = {
      for (final schema in await _store.listCollections()) schema.name: schema,
    };
    final newNames = <String>{};
    for (final schema in patch.newCollections) {
      final error = _schemaChecker.check(schema);
      if (error != null) errors.add(error);
      if (!newNames.add(schema.name)) {
        errors.add('Collection "${schema.name}" is in the list two times.');
      }
      final owner = existing[schema.name]?.ownerAppId;
      if (existing.containsKey(schema.name) && owner != null && owner != id) {
        errors.add('Collection "${schema.name}" belongs to another mini app. '
            'Put its name in "uses" to read it. Do not redefine it.');
      }
    }

    final owned = {
      for (final schema in existing.values)
        if (schema.ownerAppId == id) schema.name,
    };
    final uses = patch.uses ??
        [
          for (final name in current.spec.collections)
            if (!owned.contains(name)) name,
        ];
    for (final name in uses) {
      if (!existing.containsKey(name) && !newNames.contains(name)) {
        errors.add('Collection "$name" in "uses" does not exist.');
      }
    }

    final bound = {...owned, ...newNames, ...uses};
    final derived = patch.derived ?? current.spec.derived;
    final initialState = patch.initialState ?? current.spec.initialState;
    final report = _checkSpec(
      errors,
      screen: patch.screen ?? current.spec.screen,
      bound: bound,
      derived: derived,
      initialState: initialState,
      allCollections: {...existing.keys, ...newNames},
    );
    if (errors.isNotEmpty) return Left(_failure(errors));

    for (final schema in patch.newCollections) {
      final saved = await _store.saveCollection(
        CollectionSchema(
          name: schema.name,
          description: schema.description,
          fields: schema.fields,
          ownerAppId: id,
        ),
      );
      final failure = saved.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
    }

    final app = current.copyWith(
      name: name.trim(),
      description: (patch.description ?? current.description).trim(),
      icon: icon,
      color: color,
      spec: MiniAppSpec(
        screen: report.screen,
        collections: bound.toList(),
        derived: derived,
        initialState: initialState,
      ),
      updatedAt: _clock(),
    );
    await _apps.save(app);
    return Right(BuildResult(app: app, warnings: report.warnings));
  }

  /// Deletes the mini app with [id].
  ///
  /// If [deleteData] is true, the method also deletes the collections that
  /// the mini app owns. It keeps a collection that another mini app uses.
  /// Returns the names of the deleted collections.
  Future<Either<Failure, List<String>>> delete(
    String id, {
    bool deleteData = true,
  }) async {
    final app = await _apps.getById(id);
    if (app == null) {
      return Left(NotFoundFailure('Mini app "$id" does not exist.'));
    }
    final deleted = <String>[];
    if (deleteData) {
      final others = (await _apps.getAll()).where((a) => a.id != id);
      final usedByOthers = {
        for (final other in others) ...other.spec.collections,
      };
      for (final schema in await _store.listCollections()) {
        if (schema.ownerAppId != id || usedByOthers.contains(schema.name)) {
          continue;
        }
        final result = await _store.deleteCollection(schema.name);
        if (result.isRight()) deleted.add(schema.name);
      }
    }
    await _apps.delete(id);
    return Right(deleted);
  }

  void _checkLook(
    List<String> errors, {
    required String name,
    required String icon,
    required String color,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 40) {
      errors.add('The name must have 1 to 40 characters.');
    }
    if (!_iconName.hasMatch(icon)) {
      errors.add('Icon "$icon" is not correct. '
          'Use a Material icon name such as "check_circle".');
    }
    if (!_hexColor.hasMatch(color)) {
      errors.add('Color "$color" is not correct. Use "#RRGGBB".');
    }
  }

  SpecReport _checkSpec(
    List<String> errors, {
    required Map<String, dynamic> screen,
    required Set<String> bound,
    required Map<String, String> derived,
    required Map<String, dynamic> initialState,
    required Set<String> allCollections,
  }) {
    for (final key in [...derived.keys, ...initialState.keys]) {
      final error = NameRules.checkCollectionName(key);
      if (error != null) errors.add(error);
      if (bound.contains(key)) {
        errors.add('State key "$key" has the same name as a collection.');
      }
    }
    final duplicate = derived.keys.toSet().intersection(
          initialState.keys.toSet(),
        );
    for (final key in duplicate) {
      errors.add('"$key" is in "derived" and in "initialState". '
          'Use one of them.');
    }
    final report = _validator.validate(
      screen,
      collections: bound,
      stateKeys: {...derived.keys, ...initialState.keys},
      allCollections: allCollections,
    );
    errors.addAll(report.errors);
    return report;
  }

  ValidationFailure _failure(List<String> errors) {
    if (errors.length == 1) return ValidationFailure(errors.single);
    final lines = [
      for (var i = 0; i < errors.length; i++) '${i + 1}. ${errors[i]}',
    ];
    return ValidationFailure(
      'The mini app has ${errors.length} problems:\n${lines.join('\n')}',
    );
  }
}
