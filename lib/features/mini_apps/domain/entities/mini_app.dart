import 'package:equatable/equatable.dart';

/// The runtime part of a mini app: the Stac screen and how the screen gets
/// its state.
///
/// Example:
/// ```json
/// {
///   "collections": ["tasks"],
///   "derived": {"openCount": "length(filter(tasks, item.done == false))"},
///   "initialState": {"view": "all"},
///   "screen": {"type": "scaffold", "body": {...}}
/// }
/// ```
final class MiniAppSpec extends Equatable {
  const MiniAppSpec({
    required this.screen,
    this.collections = const [],
    this.derived = const {},
    this.initialState = const {},
  });

  /// Reads a spec. Throws a [FormatException] if [json] is not correct.
  factory MiniAppSpec.fromJson(Map<String, dynamic> json) {
    final screen = json['screen'];
    if (screen is! Map) {
      throw const FormatException('The spec needs a "screen" object.');
    }
    final collections = json['collections'];
    final derived = json['derived'];
    final initialState = json['initialState'];
    return MiniAppSpec(
      screen: Map<String, dynamic>.from(screen),
      collections: collections is List
          ? [for (final name in collections) '$name']
          : const [],
      derived: derived is Map
          ? {for (final e in derived.entries) '${e.key}': '${e.value}'}
          : const {},
      initialState: initialState is Map
          ? Map<String, dynamic>.from(initialState)
          : const {},
    );
  }

  /// The root Stac widget. It is always a `scaffold` without an `appBar`. The
  /// host page shows the title bar.
  final Map<String, dynamic> screen;

  /// Collections that the screen reads. The runtime copies the records of
  /// each collection into the Stac state key with the same name.
  final List<String> collections;

  /// Stac state keys that the runtime computes from expressions, by key.
  final Map<String, String> derived;

  /// Stac state values that the runtime sets when the mini app opens.
  final Map<String, dynamic> initialState;

  MiniAppSpec copyWith({
    Map<String, dynamic>? screen,
    List<String>? collections,
    Map<String, String>? derived,
    Map<String, dynamic>? initialState,
  }) =>
      MiniAppSpec(
        screen: screen ?? this.screen,
        collections: collections ?? this.collections,
        derived: derived ?? this.derived,
        initialState: initialState ?? this.initialState,
      );

  Map<String, dynamic> toJson() => {
        'collections': collections,
        if (derived.isNotEmpty) 'derived': derived,
        if (initialState.isNotEmpty) 'initialState': initialState,
        'screen': screen,
      };

  @override
  List<Object?> get props => [screen, collections, derived, initialState];
}

/// A mini app inside Canvas.
final class MiniApp extends Equatable {
  const MiniApp({
    required this.id,
    required this.name,
    required this.spec,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.icon = 'apps',
    this.color = '#4F46E5',
  });

  final String id;
  final String name;
  final String description;

  /// A Material icon name, for example `check_circle`.
  final String icon;

  /// A hex color, for example `#4F46E5`.
  final String color;
  final MiniAppSpec spec;
  final DateTime createdAt;
  final DateTime updatedAt;

  MiniApp copyWith({
    String? name,
    String? description,
    String? icon,
    String? color,
    MiniAppSpec? spec,
    DateTime? updatedAt,
  }) =>
      MiniApp(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        spec: spec ?? this.spec,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  /// A short form for the agent. It does not include the screen JSON.
  Map<String, dynamic> toSummaryJson() => {
        'id': id,
        'name': name,
        if (description.isNotEmpty) 'description': description,
        'icon': icon,
        'color': color,
        'collections': spec.collections,
        'updatedAt': updatedAt.toIso8601String(),
      };

  Map<String, dynamic> toJson() => {
        ...toSummaryJson(),
        'spec': spec.toJson(),
      };

  @override
  List<Object?> get props =>
      [id, name, description, icon, color, spec, createdAt, updatedAt];
}
