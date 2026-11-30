import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/entities/field_spec.dart';
import 'package:app/features/data_store/domain/services/record_coercer.dart';

/// Checks a collection schema before the store saves it.
class SchemaChecker {
  const SchemaChecker({RecordCoercer coercer = const RecordCoercer()})
      : _coercer = coercer;

  final RecordCoercer _coercer;

  static const maxFields = 40;

  /// Returns an error message, or null if [schema] is correct.
  String? check(CollectionSchema schema) {
    final nameError = NameRules.checkCollectionName(schema.name);
    if (nameError != null) return nameError;
    if (schema.fields.isEmpty) {
      return 'Collection "${schema.name}" needs at least one field.';
    }
    if (schema.fields.length > maxFields) {
      return 'Collection "${schema.name}" has more than $maxFields fields.';
    }
    final seen = <String>{};
    for (final field in schema.fields) {
      final fieldError = NameRules.checkFieldName(field.name);
      if (fieldError != null) return fieldError;
      if (!seen.add(field.name)) {
        return 'Collection "${schema.name}" has the field "${field.name}" '
            'two times.';
      }
      if (field.type == FieldType.select && field.options.isEmpty) {
        return 'Select field "${field.name}" needs an "options" list.';
      }
      if (field.defaultValue != null) {
        final error = _coercer.convert(field, field.defaultValue).error;
        if (error != null) return 'Default value is not correct. $error';
      }
    }
    return null;
  }
}
