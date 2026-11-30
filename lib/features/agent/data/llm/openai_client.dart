import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:app/features/agent/data/llm/llm_http.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';

/// [LlmClient] for the OpenAI Chat Completions API.
///
/// Other services that use the same API format also work. Set the base URL
/// in Settings for them.
class OpenAiClient implements LlmClient {
  OpenAiClient({
    required Dio dio,
    required this.apiKey,
    required this.baseUrl,
  }) : _dio = dio;

  final Dio _dio;
  final String apiKey;
  final String baseUrl;

  @override
  Future<LlmResponse> complete(
    LlmRequest request, {
    LlmCancelSignal? cancel,
  }) async {
    final data = await postJson(
      _dio,
      url: '$baseUrl/chat/completions',
      headers: {'authorization': 'Bearer $apiKey'},
      body: buildBody(request),
      cancel: cancel,
      readError: _readError,
    );
    return parseResponse(data);
  }

  /// Builds the request body. Public for tests.
  static Map<String, dynamic> buildBody(LlmRequest request) => {
        'model': request.model,
        'max_completion_tokens': request.maxTokens,
        'messages': [
          {
            'role': 'system',
            'content': request.systemContext.isEmpty
                ? request.systemPrompt
                : '${request.systemPrompt}\n\n${request.systemContext}',
          },
          ...convertMessages(request.messages),
        ],
        if (request.tools.isNotEmpty)
          'tools': [
            for (final tool in request.tools)
              {
                'type': 'function',
                'function': {
                  'name': tool.name,
                  'description': tool.description,
                  'parameters': tool.inputSchema,
                },
              },
          ],
      };

  /// Converts chat messages to the Chat Completions format. Public for tests.
  static List<Map<String, dynamic>> convertMessages(
    List<ChatMessage> messages,
  ) {
    final output = <Map<String, dynamic>>[];
    for (final message in messages) {
      switch (message.role) {
        case ChatRole.user:
          if (message.hasText) {
            output.add({'role': 'user', 'content': message.text});
          }
        case ChatRole.assistant:
          if (!message.hasText && message.toolCalls.isEmpty) continue;
          output.add({
            'role': 'assistant',
            'content': message.hasText ? message.text : null,
            if (message.toolCalls.isNotEmpty)
              'tool_calls': [
                for (final call in message.toolCalls)
                  {
                    'id': call.id,
                    'type': 'function',
                    'function': {
                      'name': call.name,
                      'arguments': jsonEncode(call.arguments),
                    },
                  },
              ],
          });
        case ChatRole.tool:
          for (final result in message.toolResults) {
            output.add({
              'role': 'tool',
              'tool_call_id': result.callId,
              'content': result.content,
            });
          }
      }
    }
    while (output.isNotEmpty && output.first['role'] != 'user') {
      output.removeAt(0);
    }
    return output;
  }

  /// Reads a Chat Completions response. Public for tests.
  static LlmResponse parseResponse(Map<String, dynamic> data) {
    final choices = data['choices'];
    final choice = choices is List && choices.isNotEmpty && choices.first is Map
        ? choices.first as Map
        : const <String, Object?>{};
    final message = choice['message'] is Map
        ? choice['message'] as Map
        : const <String, Object?>{};

    final calls = <ToolCall>[];
    final rawCalls = message['tool_calls'];
    if (rawCalls is List) {
      for (final rawCall in rawCalls) {
        if (rawCall is! Map) continue;
        final function = rawCall['function'];
        if (function is! Map) continue;
        calls.add(
          ToolCall(
            id: '${rawCall['id']}',
            name: '${function['name']}',
            arguments: _decodeArguments(function['arguments']),
          ),
        );
      }
    }

    final content = message['content'];
    final usage = data['usage'];
    return LlmResponse(
      text: content is String ? content.trim() : '',
      toolCalls: calls,
      stopReason: switch (choice['finish_reason']) {
        'stop' => StopReason.endTurn,
        'tool_calls' || 'function_call' => StopReason.toolUse,
        'length' => StopReason.maxTokens,
        'content_filter' => StopReason.refusal,
        _ => calls.isNotEmpty ? StopReason.toolUse : StopReason.other,
      },
      raw: {'provider': 'openai'},
      inputTokens:
          usage is Map ? (usage['prompt_tokens'] as num?)?.toInt() ?? 0 : 0,
      outputTokens: usage is Map
          ? (usage['completion_tokens'] as num?)?.toInt() ?? 0
          : 0,
    );
  }

  /// The model sends tool arguments as JSON text. If the text is not valid
  /// JSON, the result holds the error. The tool then reports it to the model.
  static Map<String, dynamic> _decodeArguments(Object? value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is! String || value.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } on FormatException catch (e) {
      return {'_argumentError': 'Arguments are not valid JSON: ${e.message}'};
    }
    return const {'_argumentError': 'Arguments must be a JSON object.'};
  }

  static String? _readError(Object? body) {
    if (body is Map && body['error'] is Map) {
      final message = (body['error'] as Map)['message'];
      if (message is String) return message;
    }
    return null;
  }
}
