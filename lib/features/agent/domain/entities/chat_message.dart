import 'package:equatable/equatable.dart';

/// The author of a [ChatMessage].
enum ChatRole {
  user,
  assistant,

  /// Results of tool calls. Anthropic sends them in a `user` turn. OpenAI
  /// sends them as `tool` messages.
  tool;

  static ChatRole parse(Object? value) => ChatRole.values.firstWhere(
        (role) => role.name == value,
        orElse: () => ChatRole.user,
      );
}

/// A tool call that the model asks for.
final class ToolCall extends Equatable {
  const ToolCall({
    required this.id,
    required this.name,
    required this.arguments,
  });

  factory ToolCall.fromJson(Map<String, dynamic> json) => ToolCall(
        id: '${json['id']}',
        name: '${json['name']}',
        arguments: json['arguments'] is Map
            ? Map<String, dynamic>.from(json['arguments'] as Map)
            : const {},
      );

  final String id;
  final String name;
  final Map<String, dynamic> arguments;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'arguments': arguments,
      };

  @override
  List<Object?> get props => [id, name, arguments];
}

/// The result of one [ToolCall].
final class ToolResult extends Equatable {
  const ToolResult({
    required this.callId,
    required this.name,
    required this.content,
    this.isError = false,
    this.summary = '',
    this.appId,
  });

  factory ToolResult.fromJson(Map<String, dynamic> json) => ToolResult(
        callId: '${json['callId']}',
        name: '${json['name']}',
        content: '${json['content'] ?? ''}',
        isError: json['isError'] == true,
        summary: '${json['summary'] ?? ''}',
        appId: json['appId'] as String?,
      );

  final String callId;
  final String name;

  /// The text that the model reads. Usually JSON.
  final String content;
  final bool isError;

  /// A short text for the chat screen, for example "Created To-Do".
  final String summary;

  /// The mini app that the call created, changed or opened.
  final String? appId;

  Map<String, dynamic> toJson() => {
        'callId': callId,
        'name': name,
        'content': content,
        if (isError) 'isError': true,
        if (summary.isNotEmpty) 'summary': summary,
        if (appId != null) 'appId': appId,
      };

  @override
  List<Object?> get props => [callId, name, content, isError, summary, appId];
}

/// One message in the agent chat. The format does not depend on the model
/// provider.
final class ChatMessage extends Equatable {
  const ChatMessage({
    required this.role,
    required this.createdAt,
    this.text = '',
    this.toolCalls = const [],
    this.toolResults = const [],
    this.raw,
    this.appId,
  });

  factory ChatMessage.user(String text, {String? appId, DateTime? at}) =>
      ChatMessage(
        role: ChatRole.user,
        text: text,
        appId: appId,
        createdAt: at ?? DateTime.now(),
      );

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final calls = json['toolCalls'];
    final results = json['toolResults'];
    final raw = json['raw'];
    return ChatMessage(
      role: ChatRole.parse(json['role']),
      text: '${json['text'] ?? ''}',
      toolCalls: calls is List
          ? [
              for (final call in calls)
                ToolCall.fromJson(Map<String, dynamic>.from(call as Map)),
            ]
          : const [],
      toolResults: results is List
          ? [
              for (final result in results)
                ToolResult.fromJson(Map<String, dynamic>.from(result as Map)),
            ]
          : const [],
      raw: raw is Map ? Map<String, dynamic>.from(raw) : null,
      appId: json['appId'] as String?,
      createdAt:
          DateTime.tryParse('${json['createdAt']}') ?? DateTime.now(),
    );
  }

  final ChatRole role;
  final String text;

  /// Tool calls in an assistant message.
  final List<ToolCall> toolCalls;

  /// Tool results in a tool message.
  final List<ToolResult> toolResults;

  /// The original assistant content from the provider, with its provider
  /// name, for example `{"provider": "anthropic", "content": [...]}`. The
  /// client sends it back as it is. This keeps thinking blocks intact during
  /// a tool loop.
  final Map<String, dynamic>? raw;

  /// The mini app that was open when the user sent the message.
  final String? appId;
  final DateTime createdAt;

  bool get hasText => text.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'role': role.name,
        if (text.isNotEmpty) 'text': text,
        if (toolCalls.isNotEmpty)
          'toolCalls': [for (final call in toolCalls) call.toJson()],
        if (toolResults.isNotEmpty)
          'toolResults': [for (final result in toolResults) result.toJson()],
        if (raw != null) 'raw': raw,
        if (appId != null) 'appId': appId,
        'createdAt': createdAt.toIso8601String(),
      };

  @override
  List<Object?> get props =>
      [role, text, toolCalls, toolResults, raw, appId, createdAt];
}
