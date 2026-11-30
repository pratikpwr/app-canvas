import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:app/features/agent/data/llm/llm_http.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';

/// [LlmClient] for the Claude Messages API.
///
/// The client sends the stable system prompt with a cache breakpoint, so the
/// API can reuse the tools and the system prompt between calls.
class AnthropicClient implements LlmClient {
  AnthropicClient({
    required Dio dio,
    required this.apiKey,
    required this.baseUrl,
  }) : _dio = dio;

  final Dio _dio;
  final String apiKey;
  final String baseUrl;

  static const apiVersion = '2026-10-21';

  @override
  Future<LlmResponse> complete(
    LlmRequest request, {
    LlmCancelSignal? cancel,
  }) async {
    final data = await postJson(
      _dio,
      url: '$baseUrl/v1/messages',
      headers: {
        'x-api-key': apiKey,
        'anthropic-version': apiVersion,
        // Browsers need this header for a direct call from a web build.
        if (kIsWeb) 'anthropic-dangerous-direct-browser-access': 'true',
      },
      body: buildBody(request),
      cancel: cancel,
      readError: _readError,
    );
    return parseResponse(data);
  }

  /// Builds the request body. Public for tests.
  static Map<String, dynamic> buildBody(LlmRequest request) => {
        'model': request.model,
        'max_tokens': request.maxTokens,
        'system': [
          {
            'type': 'text',
            'text': request.systemPrompt,
            'cache_control': {'type': 'ephemeral'},
          },
          if (request.systemContext.isNotEmpty)
            {'type': 'text', 'text': request.systemContext},
        ],
        if (request.tools.isNotEmpty)
          'tools': [
            for (final tool in request.tools)
              {
                'name': tool.name,
                'description': tool.description,
                'input_schema': tool.inputSchema,
              },
          ],
        'messages': convertMessages(request.messages),
      };

  /// Converts chat messages to the Messages API format. Public for tests.
  ///
  /// The API needs a user turn first. It also needs a `tool_result` block
  /// for each `tool_use` block of the turn before. The method joins
  /// neighbor turns with the same role into one turn.
  static List<Map<String, dynamic>> convertMessages(
    List<ChatMessage> messages,
  ) {
    final output = <Map<String, dynamic>>[];

    void add(String role, List<Map<String, dynamic>> blocks) {
      if (blocks.isEmpty) return;
      if (output.isNotEmpty && output.last['role'] == role) {
        (output.last['content'] as List<Map<String, dynamic>>).addAll(blocks);
      } else {
        output.add({'role': role, 'content': [...blocks]});
      }
    }

    for (final message in messages) {
      switch (message.role) {
        case ChatRole.user:
          if (message.hasText) {
            add('user', [
              {'type': 'text', 'text': message.text},
            ]);
          }
        case ChatRole.assistant:
          final raw = message.raw;
          final rawContent = raw?['content'];
          if (raw?['provider'] == 'anthropic' && rawContent is List) {
            add('assistant', [
              for (final block in rawContent)
                Map<String, dynamic>.from(block as Map),
            ]);
          } else {
            add('assistant', [
              if (message.hasText) {'type': 'text', 'text': message.text},
              for (final call in message.toolCalls)
                {
                  'type': 'tool_use',
                  'id': call.id,
                  'name': call.name,
                  'input': call.arguments,
                },
            ]);
          }
        case ChatRole.tool:
          add('user', [
            for (final result in message.toolResults)
              {
                'type': 'tool_result',
                'tool_use_id': result.callId,
                'content': result.content,
                if (result.isError) 'is_error': true,
              },
          ]);
      }
    }
    // The first turn must come from the user.
    while (output.isNotEmpty && output.first['role'] != 'user') {
      output.removeAt(0);
    }
    return output;
  }

  /// Reads a Messages API response. Public for tests.
  static LlmResponse parseResponse(Map<String, dynamic> data) {
    final content = data['content'];
    final blocks = content is List ? content : const <Object?>[];
    final text = StringBuffer();
    final calls = <ToolCall>[];
    for (final block in blocks) {
      if (block is! Map) continue;
      switch (block['type']) {
        case 'text':
          if (text.isNotEmpty) text.write('\n\n');
          text.write(block['text'] ?? '');
        case 'tool_use':
          final input = block['input'];
          calls.add(
            ToolCall(
              id: '${block['id']}',
              name: '${block['name']}',
              arguments:
                  input is Map ? Map<String, dynamic>.from(input) : const {},
            ),
          );
      }
    }
    final usage = data['usage'];
    return LlmResponse(
      text: text.toString().trim(),
      toolCalls: calls,
      stopReason: switch (data['stop_reason']) {
        'end_turn' || 'stop_sequence' => StopReason.endTurn,
        'tool_use' => StopReason.toolUse,
        'max_tokens' => StopReason.maxTokens,
        'refusal' => StopReason.refusal,
        _ => calls.isNotEmpty ? StopReason.toolUse : StopReason.other,
      },
      raw: {'provider': 'anthropic', 'content': blocks},
      inputTokens: usage is Map ? (usage['input_tokens'] as num?)?.toInt() ?? 0 : 0,
      outputTokens:
          usage is Map ? (usage['output_tokens'] as num?)?.toInt() ?? 0 : 0,
    );
  }

  static String? _readError(Object? body) {
    if (body is Map && body['error'] is Map) {
      final message = (body['error'] as Map)['message'];
      if (message is String) return message;
    }
    return null;
  }
}
