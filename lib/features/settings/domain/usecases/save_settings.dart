import 'package:dartz/dartz.dart';

import 'package:app/core/error/failures.dart';
import 'package:app/core/usecases/usecase.dart';
import 'package:app/features/settings/domain/entities/app_settings.dart';
import 'package:app/features/settings/domain/repositories/settings_repository.dart';

class SaveSettings implements UseCase<Unit, AppSettings> {
  const SaveSettings({required this.repository});

  final SettingsRepository repository;

  @override
  Future<Either<Failure, Unit>> call(AppSettings params) =>
      repository.saveSettings(params);
}
