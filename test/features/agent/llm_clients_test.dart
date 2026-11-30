import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/agent/data/llm/anthropic_client.dart';
import 'package:app/features/agent/data/llm/gemini_client.dart';
import 'package:app/features/agent/data/llm/openai_client.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';

void main() {
  final at = DateTime(2026, 11, 30);
  const call = ToolCall(
    id: 'call_1',
    name: 'list_apps',
    arguments: {'x': 1},
  );
  final conversation = [
    ChatMessage.user('Hi', at: at),
    ChatMessage(
      role: ChatRole.assistant,
      text: 'Checking.',
      toolCalls: const [call],
      createdAt: at,
    ),
    ChatMessage(
      role: ChatRole.tool,
      toolResults: const [
        ToolResult(callId: 'call_1', name: 'list_apps', content: '{"ok":true}'),
      ],
      createdAt: at,
    ),
    ChatMessage.user('Thanks', at: at),
  ];

  group('AnthropicClient', () {
    test('joins the tool result and the next user text in one turn', () {
      final messages = AnthropicClient.convertMessages(conversation);
      expect(messages.map((m) => m['role']), ['user', 'assistant', 'user']);
      final last = messages.last['content'] as List;
      expect(last.first['type'], 'tool_result');
      expect(last.first['tool_use_id'], 'call_1');
      expect(last.last['type'], 'text');
    });

    test('sends raw assistant content back as it is', () {
      final messages = AnthropicClient.convertMessages([
        ChatMessage.user('Hi', at: at),
        ChatMessage(
          role: ChatRole.assistant,
          raw: const {
            'provider': 'anthropic',
            'content': [
              {'type': 'thinking', 'thinking': '...', 'signature': 's'},
              {'type': 'text', 'text': 'Hello'},
            ],
          },
          text: 'Hello',
          createdAt: at,
        ),
      ]);
      final content = messages.last['content'] as List;
      expect(content.first['type'], 'thinking');
    });

    test('puts a cache breakpoint on the static system prompt', () {
      final body = AnthropicClient.buildBody(
        LlmRequest(
          model: 'claude-sonnet-5-5',
          systemPrompt: 'static',
          systemContext: 'dynamic',
          messages: [ChatMessage.user('Hi', at: at)],
          tools: const [],
          maxTokens: 100,
        ),
      );
      final system = body['system'] as List;
      expect((system.first as Map)['cache_control'], {'type': 'ephemeral'});
      expect((system.last as Map).containsKey('cache_control'), isFalse);
      expect(body.containsKey('temperature'), isFalse);
    });

    test('reads text and tool calls', () {
      final response = AnthropicClient.parseResponse({
        'content': [
          {'type': 'text', 'text': 'Building it.'},
          {
            'type': 'tool_use',
            'id': 'toolu_1',
            'name': 'create_app',
            'input': {'name': 'To-Do'},
          },
        ],
        'stop_reason': 'tool_use',
        'usage': {'input_tokens': 10, 'output_tokens': 5},
      });
      expect(response.text, 'Building it.');
      expect(response.stopReason, StopReason.toolUse);
      expect(response.toolCalls.single.arguments, {'name': 'To-Do'});
      expect(response.raw?['provider'], 'anthropic');
    });
  });

  group('OpenAiClient', () {
    test('sends tool results as tool messages', () {
      final messages = OpenAiClient.convertMessages(conversation);
      expect(
        messages.map((m) => m['role']),
        ['user', 'assistant', 'tool', 'user'],
      );
      final assistant = messages[1];
      final toolCalls = assistant['tool_calls'] as List;
      final function = (toolCalls.single as Map)['function'] as Map;
      expect(jsonDecode(function['arguments'] as String), {'x': 1});
      expect(messages[2]['tool_call_id'], 'call_1');
    });

    test('reads tool calls and bad JSON arguments', () {
      final response = OpenAiClient.parseResponse({
        'choices': [
          {
            'finish_reason': 'tool_calls',
            'message': {
              'content': null,
              'tool_calls': [
                {
                  'id': 'c1',
                  'type': 'function',
                  'function': {'name': 'get_app', 'arguments': '{"app_id":"a"}'},
                },
                {
                  'id': 'c2',
                  'type': 'function',
                  'function': {'name': 'get_app', 'arguments': '{oops'},
                },
              ],
            },
          },
        ],
      });
      expect(response.stopReason, StopReason.toolUse);
      expect(response.toolCalls.first.arguments, {'app_id': 'a'});
      expect(response.toolCalls.last.arguments, contains('_argumentError'));
    });
  });

  group('GeminiClient', () {
    test('uses model and user roles with function parts', () {
      final contents = GeminiClient.convertMessages(conversation);
      expect(contents.map((c) => c['role']), ['user', 'model', 'user', 'user']);
      final modelParts = contents[1]['parts'] as List;
      final call = (modelParts.last as Map)['functionCall'] as Map;
      expect(call['name'], 'list_apps');
      expect(call['args'], {'x': 1});
      final response =
          ((contents[2]['parts'] as List).single as Map)['functionResponse']
              as Map;
      expect(response['id'], 'call_1');
      expect(response['response'], {'ok': true});
    });

    test('adds a placeholder signature to calls from another provider', () {
      final contents = GeminiClient.convertMessages(conversation);
      final firstCall = (contents[1]['parts'] as List).last as Map;
      expect(firstCall['thoughtSignature'], GeminiClient.skipSignature);
    });

    test('sends Gemini parts back with their signatures', () {
      final contents = GeminiClient.convertMessages([
        ChatMessage.user('Hi', at: at),
        ChatMessage(
          role: ChatRole.assistant,
          toolCalls: const [
            ToolCall(
              id: '${GeminiClient.localIdPrefix}0_list_apps',
              name: 'list_apps',
              arguments: {},
            ),
          ],
          raw: const {
            'provider': 'gemini',
            'parts': [
              {
                'functionCall': {'name': 'list_apps', 'args': <String, dynamic>{}},
                'thoughtSignature': 'sig-1',
              },
            ],
          },
          createdAt: at,
        ),
        ChatMessage(
          role: ChatRole.tool,
          toolResults: const [
            ToolResult(
              callId: '${GeminiClient.localIdPrefix}0_list_apps',
              name: 'list_apps',
              content: 'plain text',
            ),
          ],
          createdAt: at,
        ),
      ]);
      final part = (contents[1]['parts'] as List).single as Map;
      expect(part['thoughtSignature'], 'sig-1');
      final response =
          ((contents[2]['parts'] as List).single as Map)['functionResponse']
              as Map;
      expect(response.containsKey('id'), isFalse);
      expect(response['response'], {'output': 'plain text'});
    });

    test('puts tools in parametersJsonSchema', () {
      final body = GeminiClient.buildBody(
        LlmRequest(
          model: 'gemini-3.8-flash',
          systemPrompt: 'static',
          systemContext: 'dynamic',
          messages: [ChatMessage.user('Hi', at: at)],
          tools: const [
            ToolDefinition(
              name: 'list_apps',
              description: 'List apps',
              inputSchema: {'type': 'object'},
            ),
          ],
          maxTokens: 100,
        ),
      );
      final declarations =
          ((body['tools'] as List).single as Map)['functionDeclarations']
              as List;
      expect(
        (declarations.single as Map)['parametersJsonSchema'],
        {'type': 'object'},
      );
      expect((body['systemInstruction'] as Map)['parts'], hasLength(2));
      expect(body['generationConfig'], {'maxOutputTokens': 100});
    });

    test('reads calls, skips thoughts and keeps raw parts', () {
      final response = GeminiClient.parseResponse({
        'candidates': [
          {
            'finishReason': 'STOP',
            'content': {
              'role': 'model',
              'parts': [
                {'text': 'thinking...', 'thought': true},
                {'text': 'Building it.'},
                {
                  'functionCall': {
                    'id': 'fc-1',
                    'name': 'create_app',
                    'args': {'name': 'To-Do'},
                  },
                  'thoughtSignature': 'sig',
                },
              ],
            },
          },
        ],
        'usageMetadata': {'promptTokenCount': 12, 'candidatesTokenCount': 3},
      });
      expect(response.text, 'Building it.');
      expect(response.stopReason, StopReason.toolUse);
      expect(response.toolCalls.single.id, 'fc-1');
      expect((response.raw?['parts'] as List).length, 3);
      expect(response.inputTokens, 12);
    });

    test('makes a local id when Gemini sends none', () {
      final response = GeminiClient.parseResponse({
        'candidates': [
          {
            'finishReason': 'STOP',
            'content': {
              'parts': [
                {
                  'functionCall': {'name': 'list_apps', 'args': <String, dynamic>{}},
                },
              ],
            },
          },
        ],
      });
      expect(
        response.toolCalls.single.id,
        startsWith(GeminiClient.localIdPrefix),
      );
    });

    test('throws for a blocked prompt or a malformed call', () {
      expect(
        () => GeminiClient.parseResponse({
          'promptFeedback': {'blockReason': 'SAFETY'},
        }),
        throwsA(isA<LlmException>()),
      );
      expect(
        () => GeminiClient.parseResponse({
          'candidates': [
            {'finishReason': 'MALFORMED_FUNCTION_CALL'},
          ],
        }),
        throwsA(isA<LlmException>()),
      );
    });
  });
}
