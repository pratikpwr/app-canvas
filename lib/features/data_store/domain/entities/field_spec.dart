import 'package:equatable/equatable.dart';

/// The value types that a collection field can hold.
enum FieldType {
  /// Free text.
  text,

  /// An integer or a decimal number.
  number,

  /// `true` or `false`.
  boolean,

  /// A calendar date as `YYYY-MM-DD` text.
  date,

  /// A date and a time as ISO 8601 text.
  datetime,

  /// One value from a fixed list of [FieldSpec.options].
  select;

  static FieldType? tryParse(Object? value) {
    if (value is! String) return null;
    final name = value.trim().toLowerCase();
    for (final type in FieldType.values) {
      if (type.name == name) return type;
    }
    // Accept common names that a model can send.
    return switch (name) {
      'string' => FieldType.text,
      'int' || 'integer' || 'double' || 'float' => FieldType.number,
      'bool' => FieldType.boolean,
      'enum' => FieldType.select,
      _ => null,
    };
  }
}

/// The definition of one field in a collection.
final class FieldSpec extends Equatable {
  const FieldSpec({
    required this.name,
    required this.type,
    this.required = false,
    this.options = const [],
    this.defaultValue,
    this.description = '',
  });

  /// Reads a field definition. Throws a [FormatException] if [json] is not
  /// a correct definition.
  factory FieldSpec.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    if (name is! String || name.isEmpty) {
      throw const FormatException('Each field needs a "name".');
    }
    final type = FieldType.tryParse(json['type']);
    if (type == null) {
      throw FormatException(
        'Field "$name" has an unknown type "${json['type']}". '
        'Use one of: ${FieldType.values.map((t) => t.name).join(', ')}.',
      );
    }
    final rawOptions = json['options'];
    return FieldSpec(
      name: name,
      type: type,
      required: json['required'] == true,
      options: rawOptions is List
          ? [for (final option in rawOptions) '$option']
          : const [],
      defaultValue: json['default'],
      description: json['description'] is String
          ? json['description'] as String
          : '',
    );
  }

  final String name;
  final FieldType type;
  final bool required;

  /// The allowed values when [type] is [FieldType.select].
  final List<String> options;

  /// The value that an insert uses when the input does not give one.
  final Object? defaultValue;
  final String description;

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type.name,
        if (required) 'required': true,
        if (options.isNotEmpty) 'options': options,
        if (defaultValue != null) 'default': defaultValue,
        if (description.isNotEmpty) 'description': description,
      };

  @override
  List<Object?> get props =>
      [name, type, required, options, defaultValue, description];
}
