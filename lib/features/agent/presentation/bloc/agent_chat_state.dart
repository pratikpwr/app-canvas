part of 'agent_chat_cubit.dart';

enum AgentStatus { idle, running }

/// A tool call that waits for the approval of the user.
final class PendingApproval extends Equatable {
  const PendingApproval({required this.call, required this.question});

  final ToolCall call;
  final String question;

  @override
  List<Object?> get props => [call, question];
}

/// A request to show a mini app. [nonce] makes each request unique, so the
/// page reacts to a second request for the same app.
final class OpenAppRequest extends Equatable {
  const OpenAppRequest({required this.appId, required this.nonce});

  final String appId;
  final int nonce;

  @override
  List<Object?> get props => [appId, nonce];
}

final class AgentChatState extends Equatable {
  const AgentChatState({
    this.messages = const [],
    this.status = AgentStatus.idle,
    this.loaded = false,
    this.activity,
    this.error,
    this.note,
    this.approval,
    this.openApp,
    this.settings,
  });

  final List<ChatMessage> messages;
  final AgentStatus status;

  /// True after the history has loaded.
  final bool loaded;

  /// What the agent does now, for example "Building To-Do".
  final String? activity;
  final String? error;

  /// A short notice about the last run, for example "Stopped.".
  final String? note;
  final PendingApproval? approval;
  final OpenAppRequest? openApp;
  final LlmSettings? settings;

  bool get isRunning => status == AgentStatus.running;
  bool get needsSetup => settings != null && !settings!.isConfigured;

  AgentChatState copyWith({
    List<ChatMessage>? messages,
    AgentStatus? status,
    bool? loaded,
    String? Function()? activity,
    String? Function()? error,
    String? Function()? note,
    PendingApproval? Function()? approval,
    OpenAppRequest? Function()? openApp,
    LlmSettings? settings,
  }) =>
      AgentChatState(
        messages: messages ?? this.messages,
        status: status ?? this.status,
        loaded: loaded ?? this.loaded,
        activity: activity != null ? activity() : this.activity,
        error: error != null ? error() : this.error,
        note: note != null ? note() : this.note,
        approval: approval != null ? approval() : this.approval,
        openApp: openApp != null ? openApp() : this.openApp,
        settings: settings ?? this.settings,
      );

  @override
  List<Object?> get props => [
        messages,
        status,
        loaded,
        activity,
        error,
        note,
        approval,
        openApp,
        settings,
      ];
}
