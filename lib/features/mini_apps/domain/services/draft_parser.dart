import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

/// Reads the JSON input of the `create_app` and `update_app` agent tools.
///
/// The methods throw a [FormatException] with a clear message if the input
/// has the wrong shape. The agent reads this message and corrects its call.
abstract final class DraftParser {
  static MiniAppDraft draft(Map<String, dynamic> json) {
    final name = json['name'];
    if (name is! String) {
      throw const FormatException('"name" is required and must be text.');
    }
    final screen = _screen(json['screen']);
    if (screen == null) {
      throw const FormatException('"screen" is required and must be an object.');
    }
    return MiniAppDraft(
      name: name,
      description: _text(json['description']) ?? '',
      icon: _text(json['icon']) ?? 'apps',
      color: _text(json['color']) ?? '#4F46E5',
      screen: screen,
      newCollections: _collections(json['collections']),
      uses: _names(json['uses']) ?? const [],
      derived: _derived(json['derived']) ?? const {},
      initialState: _map(json['initialState']) ?? const {},
    );
  }

  static MiniAppPatch patch(Map<String, dynamic> json) {
    final screen = json['screen'];
    if (screen != null && screen is! Map) {
      throw const FormatException('"screen" must be an object.');
    }
    return MiniAppPatch(
      name: _text(json['name']),
      description: _text(json['description']),
      icon: _text(json['icon']),
      color: _text(json['color']),
      screen: _screen(screen),
      newCollections: _collections(json['collections']),
      uses: _names(json['uses']),
      derived: _derived(json['derived']),
      initialState: _map(json['initialState']),
    );
  }

  static String? _text(Object? value) => value is String ? value : null;

  static Map<String, dynamic>? _screen(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;

  static Map<String, dynamic>? _map(Object? value) {
    if (value == null) return null;
    if (value is! Map) throw const FormatException('"initialState" must be an object.');
    return Map<String, dynamic>.from(value);
  }

  static Map<String, String>? _derived(Object? value) {
    if (value == null) return null;
    if (value is! Map) {
      throw const FormatException(
        '"derived" must be an object of key to expression text.',
      );
    }
    final derived = <String, String>{};
    for (final entry in value.entries) {
      final expression = entry.value;
      if (expression is! String) {
        throw FormatException(
          'Derived value "${entry.key}" must be an expression text.',
        );
      }
      derived['${entry.key}'] = expression;
    }
    return derived;
  }

  static List<String>? _names(Object? value) {
    if (value == null) return null;
    if (value is! List) throw const FormatException('"uses" must be a list of names.');
    return [for (final name in value) '$name'];
  }

  static List<CollectionSchema> _collections(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const FormatException('"collections" must be a list of objects.');
    }
    return [
      for (final item in value)
        if (item is Map)
          CollectionSchema.fromJson(Map<String, dynamic>.from(item))
        else
          throw const FormatException(
            'Each item in "collections" must be an object with "name" and '
            '"fields".',
          ),
    ];
  }
}
