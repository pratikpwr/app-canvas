import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:app/features/agent/data/llm/llm_http.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';

/// [LlmClient] for the Gemini API (`generateContent`).
///
/// Gemini 3 and later models put a `thoughtSignature` on the first
/// `functionCall` part. The next request must send it back in the same part.
/// Else the API returns a 400 error. This client keeps the original model
/// parts in [ChatMessage.raw] and sends them back unchanged.
class GeminiClient implements LlmClient {
  GeminiClient({
    required Dio dio,
    required this.apiKey,
    required this.baseUrl,
  }) : _dio = dio;

  final Dio _dio;
  final String apiKey;
  final String baseUrl;

  /// The prefix of tool call IDs that this client makes. Gemini does not
  /// always send an ID. The client does not send its own IDs back.
  static const localIdPrefix = 'gemini_local_';

  /// The Gemini API accepts this value in place of a missing thought
  /// signature, for example for a tool call that another provider made.
  static const skipSignature = 'skip_thought_signature_validator';

  /// Finish reasons that mean the model could not give an answer.
  static const _failureReasons = {
    'MALFORMED_FUNCTION_CALL',
    'UNEXPECTED_TOOL_CALL',
    'TOO_MANY_TOOL_CALLS',
    'MISSING_THOUGHT_SIGNATURE',
    'MALFORMED_RESPONSE',
  };

  static const _refusalReasons = {
    'SAFETY',
    'RECITATION',
    'BLOCKLIST',
    'PROHIBITED_CONTENT',
    'SPII',
  };

  @override
  Future<LlmResponse> complete(
    LlmRequest request, {
    LlmCancelSignal? cancel,
  }) async {
    // Accept both "gemini-x" and "models/gemini-x".
    final model = Uri.encodeComponent(
      request.model.trim().replaceFirst(RegExp('^models/'), ''),
    );
    final data = await postJson(
      _dio,
      url: '$baseUrl/v1beta/models/$model:generateContent',
      headers: {'x-goog-api-key': apiKey},
      body: buildBody(request),
      cancel: cancel,
      readError: _readError,
    );
    return parseResponse(data);
  }

  /// Builds the request body. Public for tests.
  static Map<String, dynamic> buildBody(LlmRequest request) => {
        'systemInstruction': {
          'parts': [
            {'text': request.systemPrompt},
            if (request.systemContext.isNotEmpty)
              {'text': request.systemContext},
          ],
        },
        'contents': convertMessages(request.messages),
        if (request.tools.isNotEmpty)
          'tools': [
            {
              'functionDeclarations': [
                for (final tool in request.tools)
                  {
                    'name': tool.name,
                    'description': tool.description,
                    // This field takes standard JSON Schema, so the same
                    // schemas work for all providers.
                    'parametersJsonSchema': tool.inputSchema,
                  },
              ],
            },
          ],
        'generationConfig': {'maxOutputTokens': request.maxTokens},
      };

  /// Converts chat messages to Gemini `contents`. Public for tests.
  static List<Map<String, dynamic>> convertMessages(
    List<ChatMessage> messages,
  ) {
    final output = <Map<String, dynamic>>[];
    for (final message in messages) {
      switch (message.role) {
        case ChatRole.user:
          if (message.hasText) {
            output.add({
              'role': 'user',
              'parts': [
                {'text': message.text},
              ],
            });
          }
        case ChatRole.assistant:
          final parts = _modelParts(message);
          if (parts.isNotEmpty) output.add({'role': 'model', 'parts': parts});
        case ChatRole.tool:
          if (message.toolResults.isEmpty) continue;
          output.add({
            'role': 'user',
            'parts': [
              for (final result in message.toolResults)
                {
                  'functionResponse': {
                    if (!result.callId.startsWith(localIdPrefix))
                      'id': result.callId,
                    'name': result.name,
                    'response': _responseObject(result),
                  },
                },
            ],
          });
      }
    }
    while (output.isNotEmpty && output.first['role'] != 'user') {
      output.removeAt(0);
    }
    return output;
  }

  /// Reads a `generateContent` response. Public for tests.
  ///
  /// Throws an [LlmException] if Gemini blocked the request or could not
  /// form an answer.
  static LlmResponse parseResponse(Map<String, dynamic> data) {
    final candidates = data['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      final feedback = data['promptFeedback'];
      final reason = feedback is Map ? feedback['blockReason'] : null;
      throw LlmException(
        reason == null
            ? 'Gemini sent no answer.'
            : 'Gemini blocked the request ($reason).',
      );
    }
    final candidate = candidates.first is Map
        ? candidates.first as Map
        : const <String, Object?>{};
    final content = candidate['content'];
    final rawParts = content is Map && content['parts'] is List
        ? content['parts'] as List
        : const <Object?>[];
    final finishReason = '${candidate['finishReason'] ?? ''}';

    final text = StringBuffer();
    final calls = <ToolCall>[];
    for (final part in rawParts) {
      if (part is! Map) continue;
      final functionCall = part['functionCall'];
      if (functionCall is Map) {
        final args = functionCall['args'];
        final id = functionCall['id'];
        calls.add(
          ToolCall(
            id: id is String && id.isNotEmpty
                ? id
                : '$localIdPrefix${calls.length}_${functionCall['name']}',
            name: '${functionCall['name']}',
            arguments: args is Map ? Map<String, dynamic>.from(args) : const {},
          ),
        );
        continue;
      }
      // Thought summaries are not part of the answer.
      if (part['thought'] == true) continue;
      final partText = part['text'];
      if (partText is String && partText.isNotEmpty) {
        if (text.isNotEmpty) text.write('\n\n');
        text.write(partText);
      }
    }

    if (calls.isEmpty && text.isEmpty && _failureReasons.contains(finishReason)) {
      throw LlmException(
        'Gemini could not form an answer ($finishReason). Try again.',
      );
    }

    final usage = data['usageMetadata'];
    return LlmResponse(
      text: text.toString().trim(),
      toolCalls: calls,
      stopReason: calls.isNotEmpty
          ? StopReason.toolUse
          : switch (finishReason) {
              'STOP' => StopReason.endTurn,
              'MAX_TOKENS' => StopReason.maxTokens,
              _ when _refusalReasons.contains(finishReason) =>
                StopReason.refusal,
              _ => StopReason.other,
            },
      raw: {'provider': 'gemini', 'parts': rawParts},
      inputTokens: usage is Map
          ? (usage['promptTokenCount'] as num?)?.toInt() ?? 0
          : 0,
      outputTokens: usage is Map
          ? (usage['candidatesTokenCount'] as num?)?.toInt() ?? 0
          : 0,
    );
  }

  /// The parts of a model turn. Uses the original Gemini parts when they
  /// exist, so the thought signatures stay intact.
  static List<Map<String, dynamic>> _modelParts(ChatMessage message) {
    final raw = message.raw;
    final rawParts = raw?['parts'];
    if (raw?['provider'] == 'gemini' && rawParts is List) {
      return [
        for (final part in rawParts)
          if (part is Map) Map<String, dynamic>.from(part),
      ];
    }
    // The turn came from another provider. It has no signatures, so the
    // first function call gets the documented placeholder.
    final parts = <Map<String, dynamic>>[
      if (message.hasText) {'text': message.text},
    ];
    for (var i = 0; i < message.toolCalls.length; i++) {
      final call = message.toolCalls[i];
      parts.add({
        'functionCall': {
          if (!call.id.startsWith(localIdPrefix)) 'id': call.id,
          'name': call.name,
          'args': call.arguments,
        },
        if (i == 0) 'thoughtSignature': skipSignature,
      });
    }
    return parts;
  }

  /// Gemini needs a JSON object as the function response. Tool results are
  /// JSON objects already. Other text goes under "output".
  static Map<String, dynamic> _responseObject(ToolResult result) {
    try {
      final decoded = jsonDecode(result.content);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } on FormatException {
      // Not JSON. Use the text as it is.
    }
    return result.isError
        ? {'error': result.content}
        : {'output': result.content};
  }

  static String? _readError(Object? body) {
    if (body is Map && body['error'] is Map) {
      final message = (body['error'] as Map)['message'];
      if (message is String) return message;
    }
    return null;
  }
}
