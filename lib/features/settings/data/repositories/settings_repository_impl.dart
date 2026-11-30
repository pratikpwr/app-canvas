import 'package:dartz/dartz.dart';

import 'package:app/core/error/exceptions.dart';
import 'package:app/core/error/failures.dart';
import 'package:app/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:app/features/settings/domain/entities/app_settings.dart';
import 'package:app/features/settings/domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl({
    required SettingsLocalDataSource localDataSource,
  }) : _local = localDataSource;

  final SettingsLocalDataSource _local;

  @override
  Future<Either<Failure, AppSettings>> getSettings() async {
    try {
      final settings = await _local.getSettings();
      return Right(settings);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveSettings(AppSettings settings) async {
    try {
      await _local.saveSettings(settings);
      return const Right(unit);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }
}
