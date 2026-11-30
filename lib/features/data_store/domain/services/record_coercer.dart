import 'package:dartz/dartz.dart';

import 'package:app/core/error/failures.dart';
import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/entities/field_spec.dart';

/// The result of one conversion. If [error] is not null, the conversion
/// failed.
typedef Converted = ({Object? value, String? error});

/// Checks input values against a collection schema and converts them to the
/// field types.
///
/// Form fields in a Stac screen always send text. For example, a number field
/// sends `"12"`. This class changes `"12"` to `12` before the store saves it.
class RecordCoercer {
  const RecordCoercer();

  static const maxTextLength = 10000;

  /// Returns the clean values, or a [ValidationFailure] that tells what to
  /// change.
  ///
  /// If [forInsert] is true, the method adds default values and checks all
  /// required fields. If [forInsert] is false, the method checks only the
  /// fields in [input].
  Either<ValidationFailure, Map<String, Object?>> coerce(
    CollectionSchema schema,
    Map<String, dynamic> input, {
    required bool forInsert,
  }) {
    final output = <String, Object?>{};
    for (final entry in input.entries) {
      // The store sets the system fields. Ignore them in the input.
      if (NameRules.systemFields.contains(entry.key)) continue;
      final field = schema.field(entry.key);
      if (field == null) {
        return Left(
          ValidationFailure(
            'Field "${entry.key}" is not in collection "${schema.name}". '
            'Known fields: ${schema.fields.map((f) => f.name).join(', ')}.',
          ),
        );
      }
      final converted = convert(field, entry.value);
      final error = converted.error;
      if (error != null) return Left(ValidationFailure(error));
      output[field.name] = converted.value;
    }

    if (forInsert) {
      for (final field in schema.fields) {
        if (output[field.name] == null && field.defaultValue != null) {
          output[field.name] = convert(field, field.defaultValue).value;
        }
      }
    }

    for (final field in schema.fields) {
      if (!field.required) continue;
      final present = output.containsKey(field.name);
      if ((forInsert || present) && output[field.name] == null) {
        return Left(
          ValidationFailure(
            'Field "${field.name}" in "${schema.name}" is required.',
          ),
        );
      }
    }
    return Right(output);
  }

  /// Converts one [value] to the type of [field]. Empty text becomes null.
  Converted convert(FieldSpec field, Object? value) {
    if (value == null) return (value: null, error: null);
    if (value is String && value.trim().isEmpty) {
      return (value: null, error: null);
    }
    Converted ok(Object? converted) => (value: converted, error: null);
    Converted fail(String expected) => (
          value: null,
          error: 'Field "${field.name}" needs $expected. It got "$value".',
        );

    return switch (field.type) {
      FieldType.text => _text(value, ok, fail),
      FieldType.number => _number(value, ok, fail),
      FieldType.boolean => _boolean(value, ok, fail),
      FieldType.date => _date(value, ok, fail),
      FieldType.datetime => _dateTime(value, ok, fail),
      FieldType.select => _select(field, value, ok, fail),
    };
  }

  Converted _text(
    Object value,
    Converted Function(Object?) ok,
    Converted Function(String) fail,
  ) {
    if (value is Map || value is List) return fail('text');
    final text = '$value';
    if (text.length > maxTextLength) {
      return fail('text of $maxTextLength characters or fewer');
    }
    return ok(text);
  }

  Converted _number(
    Object value,
    Converted Function(Object?) ok,
    Converted Function(String) fail,
  ) {
    if (value is num) return ok(value);
    if (value is String) {
      final parsed = num.tryParse(value.trim());
      if (parsed != null) return ok(parsed);
    }
    return fail('a number');
  }

  Converted _boolean(
    Object value,
    Converted Function(Object?) ok,
    Converted Function(String) fail,
  ) {
    if (value is bool) return ok(value);
    if (value is num) return ok(value != 0);
    if (value is String) {
      final text = value.trim().toLowerCase();
      if (const {'true', '1', 'yes', 'on'}.contains(text)) return ok(true);
      if (const {'false', '0', 'no', 'off'}.contains(text)) return ok(false);
    }
    return fail('true or false');
  }

  Converted _date(
    Object value,
    Converted Function(Object?) ok,
    Converted Function(String) fail,
  ) {
    final parsed = value is String ? DateTime.tryParse(value.trim()) : null;
    if (parsed == null) return fail('a date as YYYY-MM-DD');
    String two(int n) => n.toString().padLeft(2, '0');
    final year = parsed.year.toString().padLeft(4, '0');
    return ok('$year-${two(parsed.month)}-${two(parsed.day)}');
  }

  Converted _dateTime(
    Object value,
    Converted Function(Object?) ok,
    Converted Function(String) fail,
  ) {
    final parsed = value is String ? DateTime.tryParse(value.trim()) : null;
    if (parsed == null) return fail('an ISO 8601 date and time');
    return ok(parsed.toIso8601String());
  }

  Converted _select(
    FieldSpec field,
    Object value,
    Converted Function(Object?) ok,
    Converted Function(String) fail,
  ) {
    final text = '$value'.trim();
    for (final option in field.options) {
      if (option.toLowerCase() == text.toLowerCase()) return ok(option);
    }
    return fail('one of: ${field.options.join(', ')}');
  }
}
