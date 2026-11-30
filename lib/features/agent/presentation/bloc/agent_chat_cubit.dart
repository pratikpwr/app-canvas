import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/entities/llm_settings.dart';
import 'package:app/features/agent/domain/repositories/chat_history_repository.dart';
import 'package:app/features/agent/domain/repositories/llm_client.dart';
import 'package:app/features/agent/domain/services/agent_runner.dart';

part 'agent_chat_state.dart';

/// Drives the agent chat screen.
class AgentChatCubit extends Cubit<AgentChatState> {
  AgentChatCubit({
    required AgentRunner runner,
    required ChatHistoryRepository history,
    required LlmSettingsRepository settings,
  })  : _runner = runner,
        _history = history,
        _settings = settings,
        super(const AgentChatState());

  final AgentRunner _runner;
  final ChatHistoryRepository _history;
  final LlmSettingsRepository _settings;

  LlmCancelSignal? _cancel;
  Completer<bool>? _approval;
  int _openNonce = 0;

  Future<void> load() async {
    final messages = await _history.load();
    final settings = await _settings.load();
    if (isClosed) return;
    emit(state.copyWith(messages: messages, settings: settings, loaded: true));
  }

  /// Reads the settings again, for example after the user edits them.
  Future<void> refreshSettings() async {
    final settings = await _settings.load();
    if (isClosed) return;
    emit(state.copyWith(settings: settings, error: () => null));
  }

  Future<void> send(String text, {String? appId}) async {
    final prompt = text.trim();
    if (prompt.isEmpty || state.isRunning) return;

    final settings = await _settings.load();
    if (isClosed) return;
    if (!settings.isConfigured) {
      emit(
        state.copyWith(
          settings: settings,
          error: () => 'Add an API key in Settings to use the agent.',
        ),
      );
      return;
    }

    final userMessage = ChatMessage.user(prompt, appId: appId);
    await _history.append(userMessage);
    final cancel = _cancel = LlmCancelSignal();
    emit(
      state.copyWith(
        messages: [...state.messages, userMessage],
        status: AgentStatus.running,
        settings: settings,
        activity: () => 'Thinking',
        error: () => null,
        note: () => null,
      ),
    );

    try {
      final events = _runner.run(
        settings: settings,
        history: state.messages,
        approve: _askApproval,
        focusedAppId: appId,
        cancel: cancel,
      );
      await for (final event in events) {
        if (isClosed) return;
        await _handle(event);
      }
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(error: () => 'Something went wrong: $e'));
      }
    } finally {
      _cancel = null;
      if (!isClosed) {
        emit(
          state.copyWith(
            status: AgentStatus.idle,
            activity: () => null,
            approval: () => null,
          ),
        );
      }
    }
  }

  /// Stops the running request. Tool calls that already ran keep their
  /// effect.
  void stop() {
    _cancel?.cancel();
    answerApproval(approved: false);
  }

  void answerApproval({required bool approved}) {
    final pending = _approval;
    _approval = null;
    if (pending != null && !pending.isCompleted) pending.complete(approved);
    if (!isClosed && state.approval != null) {
      emit(state.copyWith(approval: () => null));
    }
  }

  Future<void> clear() async {
    if (state.isRunning) stop();
    await _history.clear();
    if (isClosed) return;
    emit(
      state.copyWith(
        messages: const [],
        error: () => null,
        note: () => null,
      ),
    );
  }

  void dismissError() => emit(state.copyWith(error: () => null));

  Future<void> _handle(AgentEvent event) async {
    switch (event) {
      case AgentMessage(:final message):
        await _history.append(message);
        if (isClosed) return;
        final opened = message.toolResults
            .where((r) => r.name == 'open_app' && !r.isError && r.appId != null)
            .lastOrNull;
        emit(
          state.copyWith(
            messages: [...state.messages, message],
            activity: () => message.role == ChatRole.tool ? 'Thinking' : null,
            openApp: opened == null
                ? null
                : () => OpenAppRequest(appId: opened.appId!, nonce: ++_openNonce),
          ),
        );
      case AgentToolStarted(:final label):
        emit(state.copyWith(activity: () => label));
      case AgentFinished(:final note):
        emit(state.copyWith(note: () => note, activity: () => null));
      case AgentFailed(:final message):
        emit(state.copyWith(error: () => message, activity: () => null));
    }
  }

  Future<bool> _askApproval(ToolCall call, String question) {
    final completer = _approval = Completer<bool>();
    emit(
      state.copyWith(
        approval: () => PendingApproval(call: call, question: question),
        activity: () => 'Waiting for your approval',
      ),
    );
    return completer.future;
  }

  @override
  Future<void> close() {
    _cancel?.cancel();
    final pending = _approval;
    if (pending != null && !pending.isCompleted) pending.complete(false);
    return super.close();
  }
}
