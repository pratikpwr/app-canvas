import 'package:equatable/equatable.dart';

import 'package:app/features/data_store/domain/entities/field_spec.dart';

/// The schema of one collection in the shared data store.
///
/// A mini app reads a collection through a Stac state key with the same name.
/// For example, the `tasks` collection is `{{tasks}}` in the screen JSON.
final class CollectionSchema extends Equatable {
  const CollectionSchema({
    required this.name,
    required this.fields,
    this.description = '',
    this.ownerAppId,
  });

  /// Reads a schema. Throws a [FormatException] if [json] is not correct.
  factory CollectionSchema.fromJson(
    Map<String, dynamic> json, {
    String? ownerAppId,
  }) {
    final name = json['name'];
    if (name is! String) {
      throw const FormatException('Each collection needs a "name".');
    }
    final rawFields = json['fields'];
    if (rawFields is! List || rawFields.isEmpty) {
      throw FormatException('Collection "$name" needs a non-empty "fields" list.');
    }
    return CollectionSchema(
      name: name,
      description: json['description'] is String
          ? json['description'] as String
          : '',
      ownerAppId: ownerAppId,
      fields: [
        for (final field in rawFields)
          if (field is Map)
            FieldSpec.fromJson(Map<String, dynamic>.from(field))
          else
            throw FormatException(
              'Collection "$name" has a field that is not an object.',
            ),
      ],
    );
  }

  final String name;
  final String description;

  /// The mini app that created the collection. Null for a shared collection.
  final String? ownerAppId;
  final List<FieldSpec> fields;

  FieldSpec? field(String fieldName) {
    for (final field in fields) {
      if (field.name == fieldName) return field;
    }
    return null;
  }

  CollectionSchema copyWith({
    String? description,
    List<FieldSpec>? fields,
    String? ownerAppId,
  }) =>
      CollectionSchema(
        name: name,
        description: description ?? this.description,
        fields: fields ?? this.fields,
        ownerAppId: ownerAppId ?? this.ownerAppId,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        if (description.isNotEmpty) 'description': description,
        if (ownerAppId != null) 'ownerAppId': ownerAppId,
        'fields': [for (final field in fields) field.toJson()],
      };

  @override
  List<Object?> get props => [name, description, ownerAppId, fields];
}

/// Rules for names that screen JSON and expressions read.
abstract final class NameRules {
  static final RegExp _identifier = RegExp(r'^[a-z][a-zA-Z0-9_]{0,39}$');

  /// Names that the system or Stac expressions already use.
  static const reserved = {
    'id', 'createdAt', 'updatedAt', 'item', 'form', 'response', 'index',
    'true', 'false', 'null', '_json', 'length', 'count', 'sum', 'avg', 'min',
    'max', 'contains', 'round', 'abs', 'floor', 'ceil', 'sqrt', 'pow', 'sin',
    'cos', 'tan', 'filter', 'sort', 'reverse', 'take',
  };

  /// Field names that every record has. A schema must not define them.
  static const systemFields = {'id', 'createdAt', 'updatedAt'};

  /// Returns an error message, or null if [name] is a correct collection or
  /// state key name.
  static String? checkCollectionName(String name) {
    if (!_identifier.hasMatch(name)) {
      return 'Name "$name" is not correct. Start with a lowercase letter. '
          'Use only letters, digits and "_". Use 40 characters or fewer.';
    }
    if (reserved.contains(name)) {
      return 'Name "$name" is reserved. Use a different name.';
    }
    return null;
  }

  /// Returns an error message, or null if [name] is a correct field name.
  static String? checkFieldName(String name) {
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9_]{0,39}$').hasMatch(name)) {
      return 'Field name "$name" is not correct. Start with a letter. '
          'Use only letters, digits and "_".';
    }
    if (systemFields.contains(name)) {
      return 'Field name "$name" is reserved. Every record already has '
          '"id", "createdAt" and "updatedAt".';
    }
    if (name == 'item' || name == 'form') {
      return 'Field name "$name" is reserved. Use a different name.';
    }
    return null;
  }
}
