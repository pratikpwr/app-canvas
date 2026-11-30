import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:stac/stac.dart';

import 'package:app/core/error/failures.dart';
import 'package:app/features/data_store/domain/entities/record_query.dart';
import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/mini_apps/presentation/runtime/mini_app_session.dart';

/// Opens the agent chat from a mini app.
typedef AskAgentCallback = void Function(
  BuildContext context, {
  required String prompt,
  String? appId,
  bool send,
});

/// All Canvas actions. Give the list to `Stac.initialize`.
List<StacActionParser<dynamic>> canvasActionParsers({
  required DataStoreRepository store,
  required MiniAppSession session,
  required AskAgentCallback onAskAgent,
}) =>
    [
      CanvasInsertActionParser(store),
      CanvasUpdateActionParser(store),
      CanvasToggleActionParser(store),
      CanvasDeleteActionParser(store),
      CanvasAskAgentActionParser(session: session, onAskAgent: onAskAgent),
    ];

/// The shared behavior of the Canvas data actions.
///
/// Each data action accepts these optional keys:
/// - `confirm`: text for a confirmation dialog before the write.
/// - `resetForm`: if true, clears the form around the button after success.
/// - `onSuccess`: a Stac action to run after success.
/// - `onError`: a Stac action to run after a failure. Without it, a snack bar
///   shows the error.
abstract class CanvasDataActionParser
    extends StacActionParser<Map<String, dynamic>> {
  const CanvasDataActionParser(this.store);

  final DataStoreRepository store;

  static final RegExp _openPlaceholder = RegExp(r'\{\{[^{}]+\}\}');

  @override
  Map<String, dynamic> getModel(Map<String, dynamic> json) => json;

  /// Runs the write. The base class handles the shared keys.
  Future<Either<Failure, Object?>> write(Map<String, dynamic> model);

  @override
  Future<dynamic> onCall(
    BuildContext context,
    Map<String, dynamic> model,
  ) async {
    final collection = model['collection'];
    if (collection is! String) {
      _showError(context, '"$actionType" needs a "collection".');
      return null;
    }
    // Stac leaves a placeholder as it is if it has no value. Do not save the
    // placeholder text as data.
    final unresolved = _findUnresolved(model);
    if (unresolved != null) {
      _showError(
        context,
        'The value $unresolved has no data. '
        'Put the button inside the form that has this field.',
      );
      return null;
    }

    final confirm = model['confirm'];
    if (confirm is String && confirm.isNotEmpty) {
      final accepted = await _confirm(context, confirm);
      if (!accepted || !context.mounted) return null;
    }

    Either<Failure, Object?> result;
    try {
      result = await write(model);
    } on FormatException catch (e) {
      result = Left(ValidationFailure(e.message));
    }
    if (!context.mounted) return null;

    final failure = result.fold<Failure?>((f) => f, (_) => null);
    if (failure != null) {
      final onError = model['onError'];
      if (onError is Map) {
        return Stac.onCallFromJson(Map<String, dynamic>.from(onError), context);
      }
      _showError(context, failure.message);
      return null;
    }

    if (model['resetForm'] == true) _resetForm(context);
    final onSuccess = model['onSuccess'];
    if (onSuccess is Map) {
      return Stac.onCallFromJson(Map<String, dynamic>.from(onSuccess), context);
    }
    return null;
  }

  /// Reads the `where` key as a list of filters.
  List<RecordFilter> filtersOf(Map<String, dynamic> model) {
    final where = model['where'];
    if (where == null) return const [];
    if (where is! List) {
      throw const FormatException('"where" must be a list of filters.');
    }
    return [
      for (final item in where)
        if (item is Map)
          RecordFilter.fromJson(Map<String, dynamic>.from(item))
        else
          throw const FormatException('Each "where" item must be an object.'),
    ];
  }

  Map<String, dynamic> valuesOf(Map<String, dynamic> model) {
    final values = model['values'];
    if (values is! Map) {
      throw FormatException('"$actionType" needs a "values" object.');
    }
    return Map<String, dynamic>.from(values);
  }

  String? idOf(Map<String, dynamic> model) {
    final id = model['id'];
    return id == null ? null : '$id';
  }

  String? _findUnresolved(Map<String, dynamic> model) {
    String? found;
    void visit(Object? node) {
      if (found != null) return;
      if (node is String) {
        final match = _openPlaceholder.firstMatch(node);
        if (match != null) found = match.group(0);
      } else if (node is Map) {
        // Nested actions run later. Stac fills them at that time.
        if (node.containsKey('actionType')) return;
        node.values.forEach(visit);
      } else if (node is List) {
        node.forEach(visit);
      }
    }

    for (final key in const ['collection', 'id', 'field', 'values', 'where']) {
      visit(model[key]);
    }
    return found;
  }

  Future<bool> _confirm(BuildContext context, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _resetForm(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<StacFormScope>();
    if (scope == null) return;
    for (final key in scope.formData.keys.toList()) {
      scope.formData[key] = '';
    }
    scope.formKey.currentState?.reset();
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

/// `canvasInsert`: adds one record.
///
/// ```json
/// {"actionType": "canvasInsert", "collection": "tasks",
///  "values": {"title": "{{form.title}}", "done": false}, "resetForm": true}
/// ```
class CanvasInsertActionParser extends CanvasDataActionParser {
  const CanvasInsertActionParser(super.store);

  @override
  String get actionType => 'canvasInsert';

  @override
  Future<Either<Failure, Object?>> write(Map<String, dynamic> model) =>
      store.insert(model['collection'] as String, [valuesOf(model)]);
}

/// `canvasUpdate`: changes the record with `id`, or the records that match
/// `where`.
class CanvasUpdateActionParser extends CanvasDataActionParser {
  const CanvasUpdateActionParser(super.store);

  @override
  String get actionType => 'canvasUpdate';

  @override
  Future<Either<Failure, Object?>> write(Map<String, dynamic> model) =>
      store.update(
        model['collection'] as String,
        values: valuesOf(model),
        id: idOf(model),
        filters: filtersOf(model),
        all: model['all'] == true,
      );
}

/// `canvasToggle`: flips a boolean `field` of the record with `id`.
class CanvasToggleActionParser extends CanvasDataActionParser {
  const CanvasToggleActionParser(super.store);

  @override
  String get actionType => 'canvasToggle';

  @override
  Future<Either<Failure, Object?>> write(Map<String, dynamic> model) {
    final id = idOf(model);
    final field = model['field'];
    if (id == null || field is! String) {
      throw const FormatException('"canvasToggle" needs "id" and "field".');
    }
    return store.toggle(model['collection'] as String, id: id, field: field);
  }
}

/// `canvasDelete`: deletes the record with `id`, or the records that match
/// `where`.
class CanvasDeleteActionParser extends CanvasDataActionParser {
  const CanvasDeleteActionParser(super.store);

  @override
  String get actionType => 'canvasDelete';

  @override
  Future<Either<Failure, Object?>> write(Map<String, dynamic> model) =>
      store.delete(
        model['collection'] as String,
        id: idOf(model),
        filters: filtersOf(model),
        all: model['all'] == true,
      );
}

/// `canvasAskAgent`: opens the agent chat with a prompt.
///
/// ```json
/// {"actionType": "canvasAskAgent", "prompt": "Suggest 3 tasks", "send": true}
/// ```
class CanvasAskAgentActionParser
    extends StacActionParser<Map<String, dynamic>> {
  const CanvasAskAgentActionParser({
    required this.session,
    required this.onAskAgent,
  });

  final MiniAppSession session;
  final AskAgentCallback onAskAgent;

  @override
  String get actionType => 'canvasAskAgent';

  @override
  Map<String, dynamic> getModel(Map<String, dynamic> json) => json;

  @override
  FutureOr<dynamic> onCall(BuildContext context, Map<String, dynamic> model) {
    final prompt = model['prompt'];
    if (prompt is! String || prompt.trim().isEmpty) return null;
    onAskAgent(
      context,
      prompt: prompt,
      appId: session.currentAppId,
      send: model['send'] != false,
    );
    return null;
  }
}
