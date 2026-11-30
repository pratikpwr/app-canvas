import 'package:app/features/mini_apps/domain/entities/mini_app.dart';

/// Stores mini apps. This repository does not check specs. Use
/// `MiniAppBuilder` to create or change a mini app.
abstract interface class MiniAppRepository {
  /// Emits all mini apps now and after each change. The most recently
  /// changed mini app comes first.
  Stream<List<MiniApp>> watchAll();

  Future<List<MiniApp>> getAll();

  Future<MiniApp?> getById(String id);

  /// Emits the mini app with [id] now and after each change. Emits null after
  /// a delete.
  Stream<MiniApp?> watchById(String id);

  /// Inserts [app], or replaces the mini app with the same id.
  Future<void> save(MiniApp app);

  Future<void> delete(String id);
}
