import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:app/core/database/app_database.dart';
import 'package:app/features/agent/domain/entities/chat_message.dart';
import 'package:app/features/agent/domain/repositories/chat_history_repository.dart';

/// [ChatHistoryRepository] on top of the local Drift (SQLite) database.
class DriftChatHistoryRepository implements ChatHistoryRepository {
  DriftChatHistoryRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  @override
  Future<List<ChatMessage>> load({int limit = 200}) async {
    final rows = await (_db.select(_db.chatMessages)
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(limit))
        .get();
    final messages = <ChatMessage>[];
    for (final row in rows.reversed) {
      try {
        messages.add(
          ChatMessage.fromJson(
            jsonDecode(row.payloadJson) as Map<String, dynamic>,
          ),
        );
      } on FormatException {
        // Skip a damaged row. The rest of the chat stays usable.
      }
    }
    return messages;
  }

  @override
  Future<void> append(ChatMessage message) async {
    await _db.into(_db.chatMessages).insert(
          ChatMessagesCompanion.insert(
            payloadJson: jsonEncode(message.toJson()),
            createdAt: message.createdAt,
          ),
        );
  }

  @override
  Future<void> clear() async {
    await _db.delete(_db.chatMessages).go();
  }
}
