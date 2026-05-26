import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/models/chat_session_model.dart';
import '../../../core/models/message_model.dart';
import '../../../core/services/chat_database_service.dart';
import '../../../core/services/gemini_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatDatabaseService _dbService = ChatDatabaseService();
  final GeminiService _geminiService = GeminiService();
  final Uuid _uuid = const Uuid();

  List<ChatSessionModel> _sessions = [];
  ChatSessionModel? _activeSession;
  List<MessageModel> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;

  // ─── Getters ───────────────────────────────────────────────

  List<ChatSessionModel> get sessions => _sessions;
  ChatSessionModel? get activeSession => _activeSession;
  List<MessageModel> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;
  bool get hasActiveSession => _activeSession != null;

  // ─── Load Sessions ────────────────────────────────────────

  Future<void> loadSessions() async {
    try {
      _isLoading = true;
      notifyListeners();

      _sessions = await _dbService.getSessions();
    } catch (e) {
      _errorMessage = 'Failed to load chat sessions.';
      debugPrint('Error loading sessions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─── Create Session ────────────────────────────────────────

  Future<ChatSessionModel?> createSession({
    String title = 'New Chat',
    String sessionType = 'text',
  }) async {
    try {
      final session = await _dbService.createSession(
        title: title,
        sessionType: sessionType,
      );

      _sessions.insert(0, session);
      _activeSession = session;
      _messages = [];
      _geminiService.resetChat();

      notifyListeners();
      return session;
    } catch (e) {
      _errorMessage = 'Failed to create chat session.';
      debugPrint('Error creating session: $e');
      notifyListeners();
      return null;
    }
  }

  // ─── Select Session ────────────────────────────────────────

  Future<void> selectSession(ChatSessionModel session) async {
    _activeSession = session;
    _messages = [];
    notifyListeners();

    try {
      _isLoading = true;
      notifyListeners();

      _messages = await _dbService.getMessages(session.id);
      _geminiService.initializeChat(history: _messages);
    } catch (e) {
      _errorMessage = 'Failed to load messages.';
      debugPrint('Error loading messages: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─── Send Message (Streaming) ──────────────────────────────

  Future<void> sendMessage(String content) async {
    if (content.trim().isEmpty || _isSending) return;
    if (_activeSession == null) return;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Insert user message into DB
      final userMessage = await _dbService.insertMessage(
        sessionId: _activeSession!.id,
        role: AppConstants.roleUser,
        content: content.trim(),
      );
      _messages.add(userMessage);
      notifyListeners();

      // 2. Create a placeholder for the AI response
      final aiMessageId = _uuid.v4();
      final aiPlaceholder = MessageModel(
        id: aiMessageId,
        sessionId: _activeSession!.id,
        userId: userMessage.userId,
        role: AppConstants.roleModel,
        content: '',
        createdAt: DateTime.now().toUtc(),
        isStreaming: true,
      );
      _messages.add(aiPlaceholder);
      notifyListeners();

      // 3. Stream the Gemini response
      final buffer = StringBuffer();
      await for (final chunk in _geminiService.sendMessageStream(content.trim())) {
        buffer.write(chunk);
        // Update the placeholder message in-place
        final index = _messages.indexWhere((m) => m.id == aiMessageId);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(
            content: buffer.toString(),
          );
          notifyListeners();
        }
      }

      // 4. Finalize: mark as not streaming and persist to DB
      final finalContent = buffer.toString();
      final aiMessage = await _dbService.insertMessage(
        sessionId: _activeSession!.id,
        role: AppConstants.roleModel,
        content: finalContent,
      );

      final index = _messages.indexWhere((m) => m.id == aiMessageId);
      if (index != -1) {
        _messages[index] = aiMessage.copyWith(isStreaming: false);
      }

      // 5. Auto-title the session if it's the first exchange
      if (_messages.where((m) => m.role == AppConstants.roleUser).length == 1) {
        await _autoTitleSession(content.trim());
      }
    } catch (e) {
      _errorMessage = 'Failed to get response. Please try again.';
      debugPrint('Error sending message: $e');

      // Remove the streaming placeholder if it failed
      _messages.removeWhere((m) => m.isStreaming);
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  // ─── Auto-title ────────────────────────────────────────────

  Future<void> _autoTitleSession(String firstMessage) async {
    try {
      // Use the first ~50 chars of the message as title
      String title = firstMessage;
      if (title.length > 50) {
        title = '${title.substring(0, 47)}...';
      }

      await _dbService.updateSessionTitle(_activeSession!.id, title);

      final idx = _sessions.indexWhere((s) => s.id == _activeSession!.id);
      if (idx != -1) {
        _sessions[idx] = _sessions[idx].copyWith(title: title);
        _activeSession = _sessions[idx];
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error auto-titling session: $e');
    }
  }

  // ─── Delete Session ────────────────────────────────────────

  Future<void> deleteSession(String sessionId) async {
    try {
      await _dbService.deleteSession(sessionId);
      _sessions.removeWhere((s) => s.id == sessionId);

      if (_activeSession?.id == sessionId) {
        _activeSession = null;
        _messages = [];
        _geminiService.resetChat();
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete session.';
      notifyListeners();
    }
  }

  // ─── Rename Session ────────────────────────────────────────

  Future<void> renameSession(String sessionId, String newTitle) async {
    try {
      await _dbService.updateSessionTitle(sessionId, newTitle);

      final idx = _sessions.indexWhere((s) => s.id == sessionId);
      if (idx != -1) {
        _sessions[idx] = _sessions[idx].copyWith(title: newTitle);
        if (_activeSession?.id == sessionId) {
          _activeSession = _sessions[idx];
        }
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Failed to rename session.';
      notifyListeners();
    }
  }

  // ─── Clear Active Session ─────────────────────────────────

  void clearActiveSession() {
    _activeSession = null;
    _messages = [];
    _geminiService.resetChat();
    notifyListeners();
  }

  // ─── Clear Error ───────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
