import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/features/agent/domain/entities/llm_settings.dart';
import 'package:app/features/agent/domain/repositories/chat_history_repository.dart';

final class AiSettingsState extends Equatable {
  const AiSettingsState({
    this.settings,
    this.saving = false,
    this.savedAt,
  });

  final LlmSettings? settings;
  final bool saving;

  /// The time of the last save. The page shows a confirmation when it
  /// changes.
  final DateTime? savedAt;

  @override
  List<Object?> get props => [settings, saving, savedAt];
}

/// Loads and saves the model settings.
class AiSettingsCubit extends Cubit<AiSettingsState> {
  AiSettingsCubit({required LlmSettingsRepository repository})
      : _repository = repository,
        super(const AiSettingsState());

  final LlmSettingsRepository _repository;

  Future<void> load() async {
    final settings = await _repository.load();
    if (!isClosed) emit(AiSettingsState(settings: settings));
  }

  /// Shows the saved settings of [provider].
  Future<void> selectProvider(LlmProvider provider) async {
    final settings = await _repository.loadFor(provider);
    if (!isClosed) emit(AiSettingsState(settings: settings));
  }

  Future<void> save(LlmSettings settings) async {
    emit(AiSettingsState(settings: settings, saving: true));
    await _repository.save(settings);
    if (!isClosed) {
      emit(AiSettingsState(settings: settings, savedAt: DateTime.now()));
    }
  }
}
