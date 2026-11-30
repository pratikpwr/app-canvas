import 'package:equatable/equatable.dart';

/// One record in a collection of the shared data store.
final class DataRecord extends Equatable {
  const DataRecord({
    required this.id,
    required this.collection,
    required this.data,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String collection;

  /// The field values. Keys are field names from the collection schema.
  final Map<String, Object?> data;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The value of [field]. This includes the system fields `id`, `createdAt`
  /// and `updatedAt`.
  Object? valueOf(String field) => switch (field) {
        'id' => id,
        'createdAt' => createdAt.toIso8601String(),
        'updatedAt' => updatedAt.toIso8601String(),
        _ => data[field],
      };

  /// The record as one flat map. Stac state and the agent tools use this
  /// form.
  Map<String, Object?> toFlatMap() => {
        ...data,
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  @override
  List<Object?> get props => [id, collection, data, createdAt, updatedAt];
}
