import 'package:equatable/equatable.dart';

import 'package:app/features/data_store/domain/entities/data_record.dart';

/// Comparison operators for a [RecordFilter].
enum FilterOp {
  eq,
  ne,
  gt,
  gte,
  lt,
  lte,

  /// Text contains the value. The match ignores letter case.
  contains;

  static FilterOp? tryParse(Object? value) {
    if (value is! String) return null;
    return switch (value.trim()) {
      'eq' || '==' || '=' => FilterOp.eq,
      'ne' || '!=' => FilterOp.ne,
      'gt' || '>' => FilterOp.gt,
      'gte' || '>=' => FilterOp.gte,
      'lt' || '<' => FilterOp.lt,
      'lte' || '<=' => FilterOp.lte,
      'contains' => FilterOp.contains,
      _ => null,
    };
  }
}

/// One condition on one field of a record.
final class RecordFilter extends Equatable {
  const RecordFilter({
    required this.field,
    required this.value,
    this.op = FilterOp.eq,
  });

  /// Reads a filter. Throws a [FormatException] if [json] is not correct.
  factory RecordFilter.fromJson(Map<String, dynamic> json) {
    final field = json['field'];
    if (field is! String || field.isEmpty) {
      throw const FormatException('Each filter needs a "field".');
    }
    final op = json.containsKey('op') ? FilterOp.tryParse(json['op']) : FilterOp.eq;
    if (op == null) {
      throw FormatException(
        'Filter on "$field" has an unknown op "${json['op']}". '
        'Use one of: ${FilterOp.values.map((o) => o.name).join(', ')}.',
      );
    }
    return RecordFilter(field: field, op: op, value: json['value']);
  }

  final String field;
  final FilterOp op;
  final Object? value;

  bool matches(DataRecord record) {
    final actual = record.valueOf(field);
    switch (op) {
      case FilterOp.eq:
        return _equal(actual, value);
      case FilterOp.ne:
        return !_equal(actual, value);
      case FilterOp.contains:
        if (actual == null || value == null) return false;
        return '$actual'.toLowerCase().contains('$value'.toLowerCase());
      case FilterOp.gt:
      case FilterOp.gte:
      case FilterOp.lt:
      case FilterOp.lte:
        final order = compareValues(actual, value);
        if (order == null) return false;
        return switch (op) {
          FilterOp.gt => order > 0,
          FilterOp.gte => order >= 0,
          FilterOp.lt => order < 0,
          _ => order <= 0,
        };
    }
  }

  static bool _equal(Object? a, Object? b) {
    if (a == null || b == null) return a == b;
    final numA = _asNum(a);
    final numB = _asNum(b);
    if (numA != null && numB != null) return numA == numB;
    return '$a' == '$b';
  }

  @override
  List<Object?> get props => [field, op, value];
}

/// Compares two field values. Numbers compare as numbers. Other values
/// compare as text, so ISO dates sort in time order. Returns null if one
/// value is null.
int? compareValues(Object? a, Object? b) {
  if (a == null || b == null) return null;
  final numA = _asNum(a);
  final numB = _asNum(b);
  if (numA != null && numB != null) return numA.compareTo(numB);
  return '$a'.compareTo('$b');
}

num? _asNum(Object? value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value.trim());
  return null;
}

/// A read request for records in one collection.
final class RecordQuery extends Equatable {
  const RecordQuery({
    required this.collection,
    this.filters = const [],
    this.sortBy = 'createdAt',
    this.descending = true,
    this.limit,
  });

  final String collection;

  /// All filters must match. An empty list matches all records.
  final List<RecordFilter> filters;
  final String sortBy;
  final bool descending;
  final int? limit;

  /// Applies the filters, the sort order and the limit to [records].
  List<DataRecord> apply(Iterable<DataRecord> records) {
    final matched = [
      for (final record in records)
        if (filters.every((filter) => filter.matches(record))) record,
    ]..sort((a, b) {
        final order = compareValues(a.valueOf(sortBy), b.valueOf(sortBy));
        // Records without a value go to the end of the list.
        final result = order ??
            (a.valueOf(sortBy) == null
                ? (b.valueOf(sortBy) == null ? 0 : 1)
                : -1);
        if (order == null) return result;
        return descending ? -result : result;
      });
    final max = limit;
    return max == null || max >= matched.length
        ? matched
        : matched.sublist(0, max);
  }

  @override
  List<Object?> get props => [collection, filters, sortBy, descending, limit];
}
