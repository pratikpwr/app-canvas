import 'package:equatable/equatable.dart';

/// The model providers that the agent can use.
enum LlmProvider {
  anthropic(
    label: 'Claude (Anthropic)',
    shortLabel: 'Claude',
    defaultModel: 'claude-sonnet-5-5',
    defaultBaseUrl: 'https://api.anthropic.com',
    suggestedModels: [
      'claude-sonnet-5-5',
      'claude-opus-5-5',
      'claude-haiku-5-5',
      'claude-fable-5-2',
    ],
  ),
  openai(
    label: 'OpenAI',
    shortLabel: 'OpenAI',
    defaultModel: 'gpt-6.2-astra',
    defaultBaseUrl: 'https://api.openai.com/v1',
    suggestedModels: ['gpt-6.2-astra', 'gpt-6-luna'],
  ),
  gemini(
    label: 'Gemini (Google)',
    shortLabel: 'Gemini',
    defaultModel: 'gemini-3.8-flash',
    defaultBaseUrl: 'https://generativelanguage.googleapis.com',
    suggestedModels: [
      'gemini-3.8-flash',
      'gemini-4-argon',
      'gemini-3.5-flash-lite',
    ],
  );

  const LlmProvider({
    required this.label,
    required this.shortLabel,
    required this.defaultModel,
    required this.defaultBaseUrl,
    required this.suggestedModels,
  });

  final String label;

  /// A short name for narrow controls, such as a segmented button.
  final String shortLabel;
  final String defaultModel;
  final String defaultBaseUrl;
  final List<String> suggestedModels;

  static LlmProvider parse(Object? value) => LlmProvider.values.firstWhere(
        (provider) => provider.name == value,
        orElse: () => LlmProvider.anthropic,
      );
}

/// The settings that the agent needs to call a model.
final class LlmSettings extends Equatable {
  const LlmSettings({
    required this.provider,
    required this.model,
    required this.apiKey,
    this.baseUrl = '',
    this.maxTokens = 32000,
  });

  factory LlmSettings.defaults([LlmProvider provider = LlmProvider.anthropic]) =>
      LlmSettings(provider: provider, model: provider.defaultModel, apiKey: '');

  final LlmProvider provider;
  final String model;

  /// The secret key for the provider. The app keeps it in secure storage.
  final String apiKey;

  /// An optional custom endpoint. Empty means [LlmProvider.defaultBaseUrl].
  /// For OpenAI, any endpoint that is compatible with Chat Completions works.
  final String baseUrl;

  /// The maximum number of output tokens for one model call.
  final int maxTokens;

  bool get isConfigured => apiKey.trim().isNotEmpty && model.trim().isNotEmpty;

  String get effectiveBaseUrl {
    final url = baseUrl.trim().isEmpty ? provider.defaultBaseUrl : baseUrl.trim();
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  LlmSettings copyWith({
    LlmProvider? provider,
    String? model,
    String? apiKey,
    String? baseUrl,
    int? maxTokens,
  }) =>
      LlmSettings(
        provider: provider ?? this.provider,
        model: model ?? this.model,
        apiKey: apiKey ?? this.apiKey,
        baseUrl: baseUrl ?? this.baseUrl,
        maxTokens: maxTokens ?? this.maxTokens,
      );

  @override
  List<Object?> get props => [provider, model, apiKey, baseUrl, maxTokens];

  /// Hides the key in logs.
  @override
  String toString() =>
      'LlmSettings(provider: ${provider.name}, model: $model, '
      'hasKey: ${apiKey.isNotEmpty}, baseUrl: $effectiveBaseUrl)';
}
