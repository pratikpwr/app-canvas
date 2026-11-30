import 'package:equatable/equatable.dart';

import 'package:app/features/agent/domain/entities/chat_message.dart';

/// A tool that the model can call.
final class ToolDefinition extends Equatable {
  const ToolDefinition({
    required this.name,
    required this.description,
    required this.inputSchema,
  });

  final String name;
  final String description;

  /// A JSON Schema object for the tool input.
  final Map<String, dynamic> inputSchema;

  @override
  List<Object?> get props => [name, description, inputSchema];
}

/// One request to a model.
final class LlmRequest extends Equatable {
  const LlmRequest({
    required this.model,
    required this.systemPrompt,
    required this.messages,
    required this.tools,
    required this.maxTokens,
    this.systemContext = '',
  });

  final String model;

  /// The part of the system prompt that does not change. Clients can cache
  /// it.
  final String systemPrompt;

  /// The part of the system prompt that changes on each request, such as the
  /// date and the list of mini apps.
  final String systemContext;
  final List<ChatMessage> messages;
  final List<ToolDefinition> tools;
  final int maxTokens;

  @override
  List<Object?> get props =>
      [model, systemPrompt, systemContext, messages, tools, maxTokens];
}

/// Why the model stopped.
enum StopReason { endTurn, toolUse, maxTokens, refusal, other }

/// One reply from a model.
final class LlmResponse extends Equatable {
  const LlmResponse({
    required this.stopReason,
    this.text = '',
    this.toolCalls = const [],
    this.raw,
    this.inputTokens = 0,
    this.outputTokens = 0,
  });

  final String text;
  final List<ToolCall> toolCalls;
  final StopReason stopReason;

  /// The original assistant content. See [ChatMessage.raw].
  final Map<String, dynamic>? raw;
  final int inputTokens;
  final int outputTokens;

  @override
  List<Object?> get props =>
      [text, toolCalls, stopReason, raw, inputTokens, outputTokens];
}

/// A model call failed. [message] is safe to show to the user.
class LlmException implements Exception {
  const LlmException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'LlmException($statusCode): $message';
}

/// Stops a running request.
class LlmCancelSignal {
  final List<void Function()> _listeners = [];
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }
}

/// Sends a conversation to a model provider.
abstract interface class LlmClient {
  /// Throws an [LlmException] if the call fails.
  Future<LlmResponse> complete(LlmRequest request, {LlmCancelSignal? cancel});
}
