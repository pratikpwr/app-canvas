import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:stac/stac.dart';

import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/mini_apps/domain/entities/mini_app.dart';

/// Connects one open mini app to the Stac state registry.
///
/// When the binder binds a mini app, it:
/// 1. Sets the initial state values of the spec.
/// 2. Copies the records of each bound collection into the state key with
///    the same name. It copies them again after each change in the store.
/// 3. Defines the derived values of the spec.
///
/// The Stac registry is global. Two open mini apps can use the same key. The
/// binder counts the users of each key. It removes a key only when the last
/// user unbinds.
class MiniAppStateBinder {
  MiniAppStateBinder({required DataStoreRepository store}) : _store = store;

  final DataStoreRepository _store;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final Set<String> _keys = {};

  /// True after each bound collection has sent its first records.
  final ValueNotifier<bool> ready = ValueNotifier(false);

  /// The number of binders that use each state key.
  static final Map<String, int> _leases = {};

  StacRegistry get _registry => StacRegistry.instance;

  void bind(MiniApp app) {
    unbind();
    final spec = app.spec;

    for (final entry in spec.initialState.entries) {
      if (entry.value == null) continue;
      _lease(entry.key);
      _registry.setValue(entry.key, entry.value);
    }

    final pending = {...spec.collections};
    for (final collection in spec.collections) {
      _lease(collection);
      _registry.setValue(collection, <Object?>[]);
      _subscriptions.add(
        _store.watchRecords(collection).listen(
          (records) {
            _registry.setValue(collection, [
              for (final record in records) record.toFlatMap(),
            ]);
            if (pending.remove(collection) && pending.isEmpty) {
              ready.value = true;
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Canvas: cannot read "$collection": $error');
            if (pending.remove(collection) && pending.isEmpty) {
              ready.value = true;
            }
          },
        ),
      );
    }

    if (spec.derived.isNotEmpty) {
      _registry.defineDerived(spec.derived);
    }
    if (pending.isEmpty) ready.value = true;
  }

  void unbind() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    for (final key in _keys) {
      final count = (_leases[key] ?? 1) - 1;
      if (count <= 0) {
        _leases.remove(key);
        _registry.removeValue(key);
      } else {
        _leases[key] = count;
      }
    }
    _keys.clear();
    ready.value = false;
  }

  void dispose() {
    unbind();
    ready.dispose();
  }

  void _lease(String key) {
    if (_keys.add(key)) {
      _leases[key] = (_leases[key] ?? 0) + 1;
    }
  }
}
