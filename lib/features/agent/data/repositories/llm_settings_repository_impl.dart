import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/features/agent/domain/entities/llm_settings.dart';
import 'package:app/features/agent/domain/repositories/chat_history_repository.dart';

/// Keeps the provider, model and base URL in shared preferences. Keeps each
/// API key in secure storage (Keychain on iOS, Keystore on Android).
class LlmSettingsRepositoryImpl implements LlmSettingsRepository {
  LlmSettingsRepositoryImpl({
    required SharedPreferences preferences,
    required FlutterSecureStorage secureStorage,
  })  : _preferences = preferences,
        _secureStorage = secureStorage;

  final SharedPreferences _preferences;
  final FlutterSecureStorage _secureStorage;

  static const _providerKey = 'canvas.llm.provider';
  static String _modelKey(LlmProvider p) => 'canvas.llm.${p.name}.model';
  static String _baseUrlKey(LlmProvider p) => 'canvas.llm.${p.name}.baseUrl';
  static String _apiKeyKey(LlmProvider p) => 'canvas.llm.${p.name}.apiKey';

  @override
  Future<LlmSettings> load() =>
      loadFor(LlmProvider.parse(_preferences.getString(_providerKey)));

  @override
  Future<LlmSettings> loadFor(LlmProvider provider) async {
    String apiKey;
    try {
      apiKey = await _secureStorage.read(key: _apiKeyKey(provider)) ?? '';
    } catch (_) {
      // Secure storage can fail, for example after an OS restore. The user
      // can enter the key again.
      apiKey = '';
    }
    return LlmSettings(
      provider: provider,
      model: _preferences.getString(_modelKey(provider)) ??
          provider.defaultModel,
      baseUrl: _preferences.getString(_baseUrlKey(provider)) ?? '',
      apiKey: apiKey,
    );
  }

  @override
  Future<void> save(LlmSettings settings) async {
    final provider = settings.provider;
    await _preferences.setString(_providerKey, provider.name);
    await _preferences.setString(_modelKey(provider), settings.model.trim());
    await _preferences.setString(_baseUrlKey(provider), settings.baseUrl.trim());
    final key = settings.apiKey.trim();
    if (key.isEmpty) {
      await _secureStorage.delete(key: _apiKeyKey(provider));
    } else {
      await _secureStorage.write(key: _apiKeyKey(provider), value: key);
    }
  }
}
