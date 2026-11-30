import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/entities/llm_settings.dart';

/// Stores the agent chat on the device.
abstract interface class ChatHistoryRepository {
  /// Returns the last [limit] messages, oldest first.
  Future<List<ChatMessage>> load({int limit = 200});

  Future<void> append(ChatMessage message);

  /// Deletes all messages.
  Future<void> clear();
}

/// Stores the model settings. The API keys go to secure storage.
abstract interface class LlmSettingsRepository {
  Future<LlmSettings> load();

  /// Loads the settings that the app keeps for [provider].
  Future<LlmSettings> loadFor(LlmProvider provider);

  Future<void> save(LlmSettings settings);
}
