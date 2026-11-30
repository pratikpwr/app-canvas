import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/agent/data/llm/anthropic_client.dart';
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
}
