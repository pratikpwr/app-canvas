import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/error/failures.dart';
import 'package:app/features/data_store/domain/entities/collection_schema.dart';
import 'package:app/features/data_store/domain/entities/field_spec.dart';
import 'package:app/features/data_store/domain/services/record_coercer.dart';
import 'package:app/features/data_store/domain/services/schema_checker.dart';

void main() {
  const coercer = RecordCoercer();
  const schema = CollectionSchema(
    name: 'expenses',
    fields: [
      FieldSpec(name: 'title', type: FieldType.text, required: true),
      FieldSpec(name: 'amount', type: FieldType.number, required: true),
      FieldSpec(name: 'paid', type: FieldType.boolean, defaultValue: false),
      FieldSpec(name: 'date', type: FieldType.date),
      FieldSpec(
        name: 'category',
        type: FieldType.select,
        options: ['Food', 'Travel'],
      ),
    ],
  );

  Map<String, Object?> ok(Map<String, dynamic> input, {bool insert = true}) =>
      coercer
          .coerce(schema, input, forInsert: insert)
          .getOrElse(() => throw StateError('expected success'));

  String error(Map<String, dynamic> input, {bool insert = true}) => coercer
      .coerce(schema, input, forInsert: insert)
      .fold((f) => f.message, (_) => throw StateError('expected failure'));

  group('RecordCoercer', () {
    test('converts form text to field types', () {
      final values = ok({
        'title': 'Lunch',
        'amount': '12.5',
        'paid': 'true',
        'date': '2026-11-30T10:00:00',
        'category': 'food',
      });
      expect(values, {
        'title': 'Lunch',
        'amount': 12.5,
        'paid': true,
        'date': '2026-11-30',
        'category': 'Food',
      });
    });

    test('adds default values on insert', () {
      expect(ok({'title': 'Taxi', 'amount': 5})['paid'], false);
    });

    test('ignores system fields', () {
      final values = ok({'title': 'A', 'amount': 1, 'id': 'x'});
      expect(values.containsKey('id'), isFalse);
    });

    test('rejects an unknown field', () {
      expect(error({'title': 'A', 'amount': 1, 'price': 2}), contains('price'));
    });

    test('rejects a value of the wrong type', () {
      expect(error({'title': 'A', 'amount': 'many'}), contains('number'));
      expect(
        error({'title': 'A', 'amount': 1, 'category': 'Rent'}),
        contains('Food, Travel'),
      );
    });

    test('checks required fields on insert only', () {
      expect(error({'title': 'A'}), contains('amount'));
      expect(ok({'paid': true}, insert: false), {'paid': true});
    });

    test('rejects an empty required field on update', () {
      expect(error({'title': ''}, insert: false), contains('required'));
    });

    test('returns a ValidationFailure', () {
      final result = coercer.coerce(schema, {'x': 1}, forInsert: true);
      expect(result.isLeft(), isTrue);
      result.fold((f) => expect(f, isA<ValidationFailure>()), (_) {});
    });
  });

  group('SchemaChecker', () {
    const checker = SchemaChecker();

    test('accepts a correct schema', () {
      expect(checker.check(schema), isNull);
    });

    test('rejects a reserved collection name', () {
      expect(
        checker.check(
          const CollectionSchema(
            name: 'filter',
            fields: [FieldSpec(name: 'a', type: FieldType.text)],
          ),
        ),
        contains('reserved'),
      );
    });

    test('rejects a system field name', () {
      expect(
        checker.check(
          const CollectionSchema(
            name: 'notes',
            fields: [FieldSpec(name: 'id', type: FieldType.text)],
          ),
        ),
        contains('reserved'),
      );
    });

    test('rejects a select field without options', () {
      expect(
        checker.check(
          const CollectionSchema(
            name: 'notes',
            fields: [FieldSpec(name: 'tag', type: FieldType.select)],
          ),
        ),
        contains('options'),
      );
    });
  });
}
