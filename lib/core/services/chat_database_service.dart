import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_constants.dart';
import '../models/chat_session_model.dart';
import '../models/message_model.dart';

/// Service for CRUD operations on chat_sessions and messages tables.
class ChatDatabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  String get _userId => _client.auth.currentUser!.id;

  // ─── Chat Sessions ────────────────────────────────────────

  /// Fetch all chat sessions for the current user, newest first.
  Future<List<ChatSessionModel>> getSessions() async {
    final data = await _client
        .from(AppConstants.chatSessionsTable)
        .select()
        .eq('user_id', _userId)
        .order('updated_at', ascending: false);

    return (data as List)
        .map((json) => ChatSessionModel.fromJson(json))
        .toList();
  }

  /// Create a new chat session and return it.
  Future<ChatSessionModel> createSession({
    String title = 'New Chat',
    String sessionType = 'text',
  }) async {
    final data = await _client
        .from(AppConstants.chatSessionsTable)
        .insert({
          'user_id': _userId,
          'title': title,
          'session_type': sessionType,
        })
        .select()
        .single();

    return ChatSessionModel.fromJson(data);
  }

  /// Update the title of a session.
  Future<void> updateSessionTitle(String sessionId, String title) async {
    await _client
        .from(AppConstants.chatSessionsTable)
        .update({'title': title})
        .eq('id', sessionId);
  }

  /// Delete a chat session (cascades to messages).
  Future<void> deleteSession(String sessionId) async {
    await _client
        .from(AppConstants.chatSessionsTable)
        .delete()
        .eq('id', sessionId);
  }

  // ─── Messages ─────────────────────────────────────────────

  /// Fetch messages for a session, oldest first. Supports pagination.
  Future<List<MessageModel>> getMessages(String sessionId, {int limit = 100, int offset = 0}) async {
    final data = await _client
        .from(AppConstants.messagesTable)
        .select()
        .eq('session_id', sessionId)
        .order('created_at', ascending: true)
        .range(offset, offset + limit - 1);

    return (data as List)
        .map((json) => MessageModel.fromJson(json))
        .toList();
  }

  /// Insert a message into the database.
  Future<MessageModel> insertMessage({
    required String sessionId,
    required String role,
    required String content,
    String? audioUrl,
  }) async {
    final data = await _client
        .from(AppConstants.messagesTable)
        .insert({
          'session_id': sessionId,
          'user_id': _userId,
          'role': role,
          'content': content,
          'audio_url': audioUrl,
        })
        .select()
        .single();

    // Also touch the session's updated_at
    await _client
        .from(AppConstants.chatSessionsTable)
        .update({'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', sessionId);

    return MessageModel.fromJson(data);
  }

  /// Delete a single message.
  Future<void> deleteMessage(String messageId) async {
    await _client
        .from(AppConstants.messagesTable)
        .delete()
        .eq('id', messageId);
  }
}
