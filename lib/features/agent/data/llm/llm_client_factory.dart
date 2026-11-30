import 'package:dio/dio.dart';

import 'package:app/features/agent/data/llm/anthropic_client.dart';
import 'package:app/features/agent/data/llm/gemini_client.dart';
import 'package:app/features/agent/data/llm/openai_client.dart';
import 'package:app/features/agent/domain/entities/llm_settings.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';

/// Makes the [LlmClient] for the current settings.
class LlmClientFactory {
  LlmClientFactory({required Dio dio}) : _dio = dio;

  final Dio _dio;

  LlmClient create(LlmSettings settings) => switch (settings.provider) {
        LlmProvider.anthropic => AnthropicClient(
            dio: _dio,
            apiKey: settings.apiKey.trim(),
            baseUrl: settings.effectiveBaseUrl,
          ),
        LlmProvider.openai => OpenAiClient(
            dio: _dio,
            apiKey: settings.apiKey.trim(),
            baseUrl: settings.effectiveBaseUrl,
          ),
        LlmProvider.gemini => GeminiClient(
            dio: _dio,
            apiKey: settings.apiKey.trim(),
            baseUrl: settings.effectiveBaseUrl,
          ),
      };
}
