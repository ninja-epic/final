import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/models/chat_session_model.dart';
import '../../../core/models/message_model.dart';
import '../../../core/services/chat_database_service.dart';
import '../../../core/services/gemini_service.dart';

// --- Providers ---

final chatDatabaseServiceProvider = Provider<ChatDatabaseService>((ref) {
  return ChatDatabaseService();
});

final geminiServiceProvider = Provider<GeminiService>((ref) {
  final dbService = ref.watch(chatDatabaseServiceProvider);
  return GeminiService(dbService);
});

// Provides the list of all chat sessions for the drawer
final sessionsProvider = FutureProvider<List<ChatSessionModel>>((ref) async {
  final dbService = ref.read(chatDatabaseServiceProvider);
  return dbService.getSessions();
});

// State class for a single active chat
class ChatState {
  final ChatSessionModel? activeSession;
  final List<MessageModel> messages;
  final bool isLoading;
  final bool isSending;
  final String? errorMessage;
  final ChatSession? generativeSession;

  const ChatState({
    this.activeSession,
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.errorMessage,
    this.generativeSession,
  });

  ChatState copyWith({
    ChatSessionModel? activeSession,
    List<MessageModel>? messages,
    bool? isLoading,
    bool? isSending,
    String? errorMessage,
    ChatSession? generativeSession,
    bool clearError = false,
  }) {
    return ChatState(
      activeSession: activeSession ?? this.activeSession,
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      generativeSession: generativeSession ?? this.generativeSession,
    );
  }
}

// Notifier to manage the active chat's state
class ChatNotifier extends StateNotifier<ChatState> {
  final ChatDatabaseService _dbService;
  final GeminiService _geminiService;
  final Ref _ref;
  final _uuid = const Uuid();

  ChatNotifier(this._dbService, this._geminiService, this._ref) : super(const ChatState());

  Future<void> createSession({String title = 'New Chat', String sessionType = 'text'}) async {
    try {
      state = state.copyWith(isLoading: true, errorMessage: null);
      
      final session = await _dbService.createSession(
        title: title,
        sessionType: sessionType,
      );

      final genSession = await _geminiService.startOrContinueChat(session.id);

      state = state.copyWith(
        activeSession: session,
        messages: [],
        generativeSession: genSession,
        isLoading: false,
      );
      
      // Refresh the session list in the drawer
      _ref.invalidate(sessionsProvider);
      
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to create chat session.',
      );
    }
  }

  Future<void> selectSession(ChatSessionModel session) async {
    state = state.copyWith(
      activeSession: session,
      messages: [],
      isLoading: true,
      errorMessage: null,
    );

    try {
      final messages = await _dbService.getMessages(session.id);
      final genSession = await _geminiService.startOrContinueChat(session.id);

      state = state.copyWith(
        messages: messages,
        generativeSession: genSession,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load messages.',
      );
    }
  }

  Future<void> sendMessage(String content) async {
    final session = state.activeSession;
    final genSession = state.generativeSession;
    
    if (content.trim().isEmpty || state.isSending || session == null || genSession == null) return;

    state = state.copyWith(isSending: true, clearError: true);

    try {
      // 1. Insert user message into DB
      final userMessage = await _dbService.insertMessage(
        sessionId: session.id,
        role: AppConstants.roleUser,
        content: content.trim(),
      );
      
      // Update local state with user message
      state = state.copyWith(messages: [...state.messages, userMessage]);

      // 2. Create a placeholder for the AI response
      final aiMessageId = _uuid.v4();
      final aiPlaceholder = MessageModel(
        id: aiMessageId,
        sessionId: session.id,
        userId: userMessage.userId,
        role: AppConstants.roleModel,
        content: '',
        createdAt: DateTime.now().toUtc(),
        isStreaming: true,
      );
      
      state = state.copyWith(messages: [...state.messages, aiPlaceholder]);

      // 3. Stream the Gemini response
      final buffer = StringBuffer();
      
      await for (final chunkText in _geminiService.sendMessage(genSession, session.id, content.trim())) {
        buffer.write(chunkText);
        
        // Update the placeholder message in-place
        final currentMessages = List<MessageModel>.from(state.messages);
        final index = currentMessages.indexWhere((m) => m.id == aiMessageId);
        
        if (index != -1) {
          currentMessages[index] = currentMessages[index].copyWith(
            content: buffer.toString(),
          );
          state = state.copyWith(messages: currentMessages);
        }
      }

      // 4. Finalize: mark as not streaming
      // (The GeminiService already persisted the full response to the DB)
      final currentMessages = List<MessageModel>.from(state.messages);
      final index = currentMessages.indexWhere((m) => m.id == aiMessageId);
      if (index != -1) {
        currentMessages[index] = currentMessages[index].copyWith(isStreaming: false);
        state = state.copyWith(messages: currentMessages);
      }

      // 5. Auto-title the session if it's the first exchange
      if (state.messages.where((m) => m.role == AppConstants.roleUser).length == 1) {
        await _autoTitleSession(content.trim());
      }
      
    } catch (e) {
      // Remove the streaming placeholder if it failed
      final currentMessages = state.messages.where((m) => !m.isStreaming).toList();
      state = state.copyWith(
        errorMessage: 'Failed to get response: $e',
        messages: currentMessages,
      );
    } finally {
      state = state.copyWith(isSending: false);
    }
  }

  Future<void> _autoTitleSession(String firstMessage) async {
    final session = state.activeSession;
    if (session == null) return;
    
    try {
      final title = await _geminiService.generateSessionTitle(firstMessage);
      await _dbService.updateSessionTitle(session.id, title);
      
      state = state.copyWith(
        activeSession: session.copyWith(title: title),
      );
      
      _ref.invalidate(sessionsProvider);
    } catch (e) {
      // Ignored
    }
  }

  Future<void> deleteSession(String sessionId) async {
    try {
      await _dbService.deleteSession(sessionId);
      
      if (state.activeSession?.id == sessionId) {
        state = const ChatState(); // Reset
      }
      
      _ref.invalidate(sessionsProvider);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to delete session.');
    }
  }

  Future<void> renameSession(String sessionId, String newTitle) async {
    try {
      await _dbService.updateSessionTitle(sessionId, newTitle);
      
      if (state.activeSession?.id == sessionId) {
        state = state.copyWith(
          activeSession: state.activeSession!.copyWith(title: newTitle),
        );
      }
      
      _ref.invalidate(sessionsProvider);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to rename session.');
    }
  }
}

// Provider for the ChatNotifier
final chatNotifierProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final dbService = ref.watch(chatDatabaseServiceProvider);
  final geminiService = ref.watch(geminiServiceProvider);
  return ChatNotifier(dbService, geminiService, ref);
});
