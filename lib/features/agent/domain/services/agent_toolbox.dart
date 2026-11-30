import 'dart:convert';

import 'package:app/core/error/failures.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';
import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/entities/data_record.dart';
import 'package:app/features/data_store/domain/entities/record_query.dart';
import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';
import 'package:app/features/mini_apps/domain/services/draft_parser.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

/// The tools that the agent can call, and the code that runs them.
class AgentToolbox {
  AgentToolbox({
    required MiniAppRepository apps,
    required MiniAppBuilder builder,
    required DataStoreRepository store,
  })  : _apps = apps,
        _builder = builder,
        _store = store;

  final MiniAppRepository _apps;
  final MiniAppBuilder _builder;
  final DataStoreRepository _store;

  static const defaultQueryLimit = 50;
  static const maxQueryLimit = 200;
  static const maxResultChars = 24000;

  List<ToolDefinition> get definitions => _definitions;

  /// Returns a question for the user if [call] needs approval before it
  /// runs. Returns null if the call can run now.
  Future<String?> approvalQuestion(ToolCall call) async {
    final args = call.arguments;
    switch (call.name) {
      case 'delete_app':
        final app = await _apps.getById('${args['app_id']}');
        final name = app?.name ?? '${args['app_id']}';
        return args['delete_data'] == false
            ? 'Delete the mini app "$name"? Its data stays.'
            : 'Delete the mini app "$name" and its data?';
      case 'delete_records':
        final count = await _countTargets(args);
        return 'Delete $count record${count == 1 ? '' : 's'} from '
            '"${args['collection']}"?';
      case 'update_records':
        if (args['id'] != null) return null;
        final count = await _countTargets(args);
        return 'Change $count record${count == 1 ? '' : 's'} in '
            '"${args['collection']}"?';
    }
    return null;
  }

  /// Runs [call]. The method never throws. A failure becomes an error
  /// result that the model can read.
  Future<ToolResult> execute(ToolCall call) async {
    final args = call.arguments;
    final argumentError = args['_argumentError'];
    if (argumentError is String) {
      return _error(call, argumentError);
    }
    try {
      return switch (call.name) {
        'list_apps' => await _listApps(call),
        'get_app' => await _getApp(call),
        'create_app' => await _createApp(call),
        'update_app' => await _updateApp(call),
        'delete_app' => await _deleteApp(call),
        'open_app' => await _openApp(call),
        'list_collections' => await _listCollections(call),
        'save_collection' => await _saveCollection(call),
        'query_records' => await _queryRecords(call),
        'insert_records' => await _insertRecords(call),
        'update_records' => await _updateRecords(call),
        'delete_records' => await _deleteRecords(call),
        _ => _error(call, 'Tool "${call.name}" does not exist.'),
      };
    } on FormatException catch (e) {
      return _error(call, e.message);
    } catch (e) {
      return _error(call, 'The tool failed: $e');
    }
  }

  // ── Mini apps ────────────────────────────────────────────────────────────

  Future<ToolResult> _listApps(ToolCall call) async {
    final apps = await _apps.getAll();
    return _ok(
      call,
      {'apps': [for (final app in apps) app.toSummaryJson()]},
      summary: 'Read ${apps.length} mini app${apps.length == 1 ? '' : 's'}',
    );
  }

  Future<ToolResult> _getApp(ToolCall call) async {
    final id = _requireText(call.arguments, 'app_id');
    final app = await _apps.getById(id);
    if (app == null) return _error(call, 'Mini app "$id" does not exist.');
    return _ok(call, {'app': app.toJson()}, summary: 'Read ${app.name}');
  }

  Future<ToolResult> _createApp(ToolCall call) async {
    final draft = DraftParser.draft(call.arguments);
    final result = await _builder.create(draft);
    return result.fold(
      (failure) => _failure(call, failure),
      (built) => _ok(
        call,
        {
          'app_id': built.app.id,
          'collections': built.app.spec.collections,
          if (built.warnings.isNotEmpty) 'warnings': built.warnings,
          'message': 'Created. The user can open it from the canvas.',
        },
        summary: 'Created ${built.app.name}',
        appId: built.app.id,
      ),
    );
  }

  Future<ToolResult> _updateApp(ToolCall call) async {
    final id = _requireText(call.arguments, 'app_id');
    final patch = DraftParser.patch(call.arguments);
    final result = await _builder.update(id, patch);
    return result.fold(
      (failure) => _failure(call, failure),
      (built) => _ok(
        call,
        {
          'app_id': built.app.id,
          'collections': built.app.spec.collections,
          if (built.warnings.isNotEmpty) 'warnings': built.warnings,
          'message': 'Updated.',
        },
        summary: 'Updated ${built.app.name}',
        appId: built.app.id,
      ),
    );
  }

  Future<ToolResult> _deleteApp(ToolCall call) async {
    final id = _requireText(call.arguments, 'app_id');
    final app = await _apps.getById(id);
    final result = await _builder.delete(
      id,
      deleteData: call.arguments['delete_data'] != false,
    );
    return result.fold(
      (failure) => _failure(call, failure),
      (deleted) => _ok(
        call,
        {'deleted_app': id, 'deleted_collections': deleted},
        summary: 'Deleted ${app?.name ?? id}',
      ),
    );
  }

  Future<ToolResult> _openApp(ToolCall call) async {
    final id = _requireText(call.arguments, 'app_id');
    final app = await _apps.getById(id);
    if (app == null) return _error(call, 'Mini app "$id" does not exist.');
    return _ok(
      call,
      {'opened': id},
      summary: 'Opened ${app.name}',
      appId: id,
    );
  }

  // ── Collections ──────────────────────────────────────────────────────────

  Future<ToolResult> _listCollections(ToolCall call) async {
    final collections = await _store.listCollections();
    final counts = await _store.countRecords();
    final apps = {for (final app in await _apps.getAll()) app.id: app.name};
    return _ok(
      call,
      {
        'collections': [
          for (final schema in collections)
            {
              ...schema.toJson(),
              if (schema.ownerAppId != null)
                'ownerAppName': apps[schema.ownerAppId] ?? '(deleted app)',
              'recordCount': counts[schema.name] ?? 0,
            },
        ],
      },
      summary: 'Read ${collections.length} collections',
    );
  }

  Future<ToolResult> _saveCollection(ToolCall call) async {
    final args = call.arguments;
    final schema = CollectionSchema.fromJson(
      args,
      ownerAppId: args['owner_app_id'] as String?,
    );
    final result = await _store.saveCollection(schema);
    return result.fold(
      (failure) => _failure(call, failure),
      (saved) => _ok(
        call,
        {'collection': saved.toJson()},
        summary: 'Saved collection ${saved.name}',
      ),
    );
  }

  // ── Records ──────────────────────────────────────────────────────────────

  Future<ToolResult> _queryRecords(ToolCall call) async {
    final args = call.arguments;
    final collection = _requireText(args, 'collection');
    final limit = _int(args['limit']) ?? defaultQueryLimit;
    final query = RecordQuery(
      collection: collection,
      filters: _filters(args['where']),
      sortBy: args['sort_by'] is String ? args['sort_by'] as String : 'createdAt',
      descending: args['descending'] != false,
      limit: limit < 1 ? 1 : (limit > maxQueryLimit ? maxQueryLimit : limit),
    );
    final result = await _store.query(query);
    return result.fold(
      (failure) => _failure(call, failure),
      (records) => _ok(
        call,
        {
          'collection': collection,
          'count': records.length,
          'records': [for (final record in records) _shorten(record)],
        },
        summary: 'Read ${records.length} from $collection',
      ),
    );
  }

  Future<ToolResult> _insertRecords(ToolCall call) async {
    final args = call.arguments;
    final collection = _requireText(args, 'collection');
    final rawRecords = args['records'];
    if (rawRecords is! List) {
      return _error(call, '"records" must be a list of objects.');
    }
    final values = [
      for (final record in rawRecords)
        if (record is Map)
          Map<String, dynamic>.from(record)
        else
          throw const FormatException('Each record must be an object.'),
    ];
    final result = await _store.insert(collection, values);
    return result.fold(
      (failure) => _failure(call, failure),
      (records) => _ok(
        call,
        {
          'inserted': records.length,
          'ids': [for (final record in records) record.id],
        },
        summary: 'Added ${records.length} to $collection',
      ),
    );
  }

  Future<ToolResult> _updateRecords(ToolCall call) async {
    final args = call.arguments;
    final collection = _requireText(args, 'collection');
    final values = args['values'];
    if (values is! Map) return _error(call, '"values" must be an object.');
    final result = await _store.update(
      collection,
      values: Map<String, dynamic>.from(values),
      id: args['id'] == null ? null : '${args['id']}',
      filters: _filters(args['where']),
      all: args['all'] == true,
    );
    return result.fold(
      (failure) => _failure(call, failure),
      (count) => _ok(
        call,
        {'updated': count},
        summary: 'Changed $count in $collection',
      ),
    );
  }

  Future<ToolResult> _deleteRecords(ToolCall call) async {
    final args = call.arguments;
    final collection = _requireText(args, 'collection');
    final result = await _store.delete(
      collection,
      id: args['id'] == null ? null : '${args['id']}',
      filters: _filters(args['where']),
      all: args['all'] == true,
    );
    return result.fold(
      (failure) => _failure(call, failure),
      (count) => _ok(
        call,
        {'deleted': count},
        summary: 'Deleted $count from $collection',
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Future<int> _countTargets(Map<String, dynamic> args) async {
    final collection = args['collection'];
    if (collection is! String) return 0;
    if (args['id'] != null) return 1;
    List<RecordFilter>? filters;
    try {
      filters = _filters(args['where']);
    } on FormatException {
      filters = null;
    }
    if (filters == null) return 0;
    if (filters.isEmpty && args['all'] != true) return 0;
    final result = await _store.query(
      RecordQuery(collection: collection, filters: filters),
    );
    return result.fold((_) => 0, (records) => records.length);
  }

  List<RecordFilter> _filters(Object? where) {
    if (where == null) return const [];
    if (where is! List) {
      throw const FormatException('"where" must be a list of filters.');
    }
    return [
      for (final item in where)
        if (item is Map)
          RecordFilter.fromJson(Map<String, dynamic>.from(item))
        else
          throw const FormatException('Each filter must be an object.'),
    ];
  }

  Map<String, Object?> _shorten(DataRecord record) => {
        for (final entry in record.toFlatMap().entries)
          entry.key: entry.value is String && (entry.value as String).length > 500
              ? '${(entry.value as String).substring(0, 500)}…'
              : entry.value,
      };

  String _requireText(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('"$key" is required and must be text.');
  }

  int? _int(Object? value) => switch (value) {
        final int v => v,
        final num v => v.toInt(),
        final String v => int.tryParse(v),
        _ => null,
      };

  ToolResult _ok(
    ToolCall call,
    Map<String, dynamic> data, {
    required String summary,
    String? appId,
  }) {
    var content = jsonEncode({'ok': true, ...data});
    if (content.length > maxResultChars) {
      content = '${content.substring(0, maxResultChars)}… '
          '(The result is cut. Use a smaller "limit" or "where" filters.)';
    }
    return ToolResult(
      callId: call.id,
      name: call.name,
      content: content,
      summary: summary,
      appId: appId,
    );
  }

  ToolResult _failure(ToolCall call, Failure failure) =>
      _error(call, failure.message);

  ToolResult _error(ToolCall call, String message) => ToolResult(
        callId: call.id,
        name: call.name,
        content: jsonEncode({'ok': false, 'error': message}),
        isError: true,
        summary: _errorSummary(call.name),
      );

  static String _errorSummary(String tool) => switch (tool) {
        'create_app' => 'Could not create the app',
        'update_app' => 'Could not update the app',
        _ => '${tool.replaceAll('_', ' ')} failed',
      };
}

// ── Tool definitions ─────────────────────────────────────────────────────────

const Map<String, dynamic> _whereSchema = {
  'type': 'array',
  'description': 'Filters. All must match.',
  'items': {
    'type': 'object',
    'properties': {
      'field': {'type': 'string'},
      'op': {
        'type': 'string',
        'enum': ['eq', 'ne', 'gt', 'gte', 'lt', 'lte', 'contains'],
      },
      'value': {},
    },
    'required': ['field', 'value'],
  },
};

const Map<String, dynamic> _fieldsSchema = {
  'type': 'array',
  'items': {
    'type': 'object',
    'properties': {
      'name': {'type': 'string'},
      'type': {
        'type': 'string',
        'enum': ['text', 'number', 'boolean', 'date', 'datetime', 'select'],
      },
      'required': {'type': 'boolean'},
      'options': {
        'type': 'array',
        'items': {'type': 'string'},
        'description': 'Allowed values for a select field.',
      },
      'default': {'description': 'Value for new records without one.'},
      'description': {'type': 'string'},
    },
    'required': ['name', 'type'],
  },
};

const Map<String, dynamic> _collectionSchema = {
  'type': 'object',
  'properties': {
    'name': {
      'type': 'string',
      'description': 'Unique name, lowerCamelCase or snake_case. It is also '
          'the Stac state key, for example "tasks" is {{tasks}}.',
    },
    'description': {'type': 'string'},
    'fields': _fieldsSchema,
  },
  'required': ['name', 'fields'],
};

const Map<String, dynamic> _appProperties = {
  'name': {'type': 'string', 'description': 'Short name, 40 characters max.'},
  'description': {'type': 'string'},
  'icon': {
    'type': 'string',
    'description': 'Material icon name, for example "task_alt".',
  },
  'color': {'type': 'string', 'description': 'Accent color as "#RRGGBB".'},
  'collections': {
    'type': 'array',
    'description': 'Collections that this app creates and owns.',
    'items': _collectionSchema,
  },
  'uses': {
    'type': 'array',
    'items': {'type': 'string'},
    'description': 'Existing collections from other apps that this app '
        'also reads and writes.',
  },
  'derived': {
    'type': 'object',
    'additionalProperties': {'type': 'string'},
    'description': 'State keys computed from expressions, for example '
        '{"openCount": "length(filter(tasks, item.done != true))"}.',
  },
  'initialState': {
    'type': 'object',
    'description': 'State values set when the app opens, for example '
        '{"view": "all"}.',
  },
  'screen': {
    'type': 'object',
    'description': 'The Stac JSON root: a "scaffold" without "appBar".',
  },
};

final List<ToolDefinition> _definitions = [
  const ToolDefinition(
    name: 'list_apps',
    description: 'List all mini apps with their ids and collections.',
    inputSchema: {'type': 'object', 'properties': <String, dynamic>{}},
  ),
  const ToolDefinition(
    name: 'get_app',
    description: 'Read one mini app, with its full spec and screen JSON. '
        'Call this before update_app.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'app_id': {'type': 'string'},
      },
      'required': ['app_id'],
    },
  ),
  const ToolDefinition(
    name: 'create_app',
    description: 'Create a new mini app with its collections and its Stac '
        'screen. Canvas checks the input. If the result has errors, fix them '
        'and call again.',
    inputSchema: {
      'type': 'object',
      'properties': _appProperties,
      'required': ['name', 'icon', 'color', 'screen'],
    },
  ),
  const ToolDefinition(
    name: 'update_app',
    description: 'Change a mini app. Give only the keys to change. "screen" '
        'replaces the full screen. Items in "collections" create new '
        'collections, or replace the schema of collections that this app '
        'owns. Existing records stay.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'app_id': {'type': 'string'},
        ..._appProperties,
      },
      'required': ['app_id'],
    },
  ),
  const ToolDefinition(
    name: 'delete_app',
    description: 'Delete a mini app. By default, also delete the collections '
        'that it owns, unless another app uses them. The user must approve.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'app_id': {'type': 'string'},
        'delete_data': {'type': 'boolean', 'default': true},
      },
      'required': ['app_id'],
    },
  ),
  const ToolDefinition(
    name: 'open_app',
    description: 'Show a mini app on the screen of the user.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'app_id': {'type': 'string'},
      },
      'required': ['app_id'],
    },
  ),
  const ToolDefinition(
    name: 'list_collections',
    description: 'List all collections in the shared data store, with '
        'fields, owner app and record count.',
    inputSchema: {'type': 'object', 'properties': <String, dynamic>{}},
  ),
  const ToolDefinition(
    name: 'save_collection',
    description: 'Create a collection, or replace the schema of an '
        'existing one. Existing records stay. Use create_app or update_app '
        'for collections that belong to an app.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'name': {'type': 'string'},
        'description': {'type': 'string'},
        'fields': _fieldsSchema,
        'owner_app_id': {'type': 'string'},
      },
      'required': ['name', 'fields'],
    },
  ),
  const ToolDefinition(
    name: 'query_records',
    description: 'Read records of a collection. Each record has "id", '
        '"createdAt" and "updatedAt" plus its fields.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'collection': {'type': 'string'},
        'where': _whereSchema,
        'sort_by': {'type': 'string', 'default': 'createdAt'},
        'descending': {'type': 'boolean', 'default': true},
        'limit': {'type': 'integer', 'default': 50, 'maximum': 200},
      },
      'required': ['collection'],
    },
  ),
  const ToolDefinition(
    name: 'insert_records',
    description: 'Add records to a collection. Values must agree with the '
        'schema. Give up to 500 records in one call.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'collection': {'type': 'string'},
        'records': {
          'type': 'array',
          'items': {'type': 'object'},
        },
      },
      'required': ['collection', 'records'],
    },
  ),
  const ToolDefinition(
    name: 'update_records',
    description: 'Change field values of one record ("id"), or of all '
        'records that match "where". A change to more than one record needs '
        'the approval of the user.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'collection': {'type': 'string'},
        'values': {'type': 'object'},
        'id': {'type': 'string'},
        'where': _whereSchema,
        'all': {'type': 'boolean'},
      },
      'required': ['collection', 'values'],
    },
  ),
  const ToolDefinition(
    name: 'delete_records',
    description: 'Delete one record ("id"), or all records that match '
        '"where". The user must approve.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'collection': {'type': 'string'},
        'id': {'type': 'string'},
        'where': _whereSchema,
        'all': {'type': 'boolean'},
      },
      'required': ['collection'],
    },
  ),
];
