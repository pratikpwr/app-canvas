import 'package:dartz/dartz.dart';

import 'package:app/core/error/failures.dart';
import 'package:app/features/settings/domain/entities/app_settings.dart';

abstract interface class SettingsRepository {
  Future<Either<Failure, AppSettings>> getSettings();
  Future<Either<Failure, Unit>> saveSettings(AppSettings settings);
}
