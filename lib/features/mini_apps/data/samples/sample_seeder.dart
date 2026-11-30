import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/core/logging/app_logger.dart';
import 'package:app/features/mini_apps/data/samples/sample_apps.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';
import 'package:app/features/mini_apps/domain/services/draft_parser.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

/// Adds the sample To-Do mini app on the first launch. The canvas is then
/// not empty, and the runtime works before the user adds an API key.
class SampleSeeder {
  SampleSeeder({
    required SharedPreferences preferences,
    required MiniAppRepository apps,
    required MiniAppBuilder builder,
    required AppLogger logger,
  })  : _preferences = preferences,
        _apps = apps,
        _builder = builder,
        _logger = logger;

  final SharedPreferences _preferences;
  final MiniAppRepository _apps;
  final MiniAppBuilder _builder;
  final AppLogger _logger;

  static const _seededKey = 'canvas.seeded.v1';

  Future<void> seedIfNeeded() async {
    if (_preferences.getBool(_seededKey) ?? false) return;
    if ((await _apps.getAll()).isEmpty) {
      final result = await _builder.create(DraftParser.draft(sampleTodoApp));
      result.fold(
        (failure) => _logger.warning('Sample app failed: ${failure.message}'),
        (_) => _logger.info('Added the sample To-Do app.'),
      );
    }
    await _preferences.setBool(_seededKey, true);
  }
}
