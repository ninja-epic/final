import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../constants/app_constants.dart';
import '../models/message_model.dart';
import 'chat_database_service.dart';

class GeminiService {
  late final GenerativeModel _model;
  final ChatDatabaseService _dbService;

  GeminiService(this._dbService) {
    _initModel();
  }

  void _initModel() {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('GEMINI_API_KEY is not set in .env');
    }

    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.9,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 8192,
      ),
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.medium),
      ],
      systemInstruction: Content.system(
        'You are GeminiChat AI — an expert, friendly, and concise assistant. '
        'You help users with questions, creative tasks, coding, analysis, and more. '
        'Format your responses using Markdown when helpful. '
        'Be conversational but precise.',
      ),
    );
  }

  /// Load existing messages from Supabase and return a ChatSession.
  /// Keeps the last 20 messages in the context window.
  Future<ChatSession> startOrContinueChat(String sessionId) async {
    final messages = await _dbService.getMessages(sessionId);
    
    // Context Window: keep the last 20 messages
    final recentMessages = messages.length > 20 
        ? messages.sublist(messages.length - 20) 
        : messages;

    final history = recentMessages.map((msg) {
      return Content(
        msg.role == AppConstants.roleUser ? 'user' : 'model',
        [TextPart(msg.content)],
      );
    }).toList();

    return _model.startChat(history: history);
  }

  /// Sends a message and streams the response token by token.
  /// On complete, it saves the full response to Supabase.
  Stream<String> sendMessage(ChatSession chat, String sessionId, String userMessage) async* {
    try {
      final responseStream = chat.sendMessageStream(Content.text(userMessage));
      final buffer = StringBuffer();

      await for (final chunk in responseStream) {
        final text = chunk.text;
        if (text != null && text.isNotEmpty) {
          buffer.write(text);
          yield text;
        }
      }

      // On complete, save the model's message to the DB
      final fullResponse = buffer.toString();
      if (fullResponse.isNotEmpty) {
         await _dbService.insertMessage(
          sessionId: sessionId,
          role: AppConstants.roleModel,
          content: fullResponse,
        );
      }
    } on GenerativeAIException catch (e, stackTrace) {
      await Sentry.captureException(e, stackTrace: stackTrace);
      throw Exception('AI generation failed: ${e.message}');
    } catch (e, stackTrace) {
      await Sentry.captureException(e, stackTrace: stackTrace);
      throw Exception('An unexpected error occurred: $e');
    }
  }

  /// Generates a 4-6 word title based on the first user message.
  Future<String> generateSessionTitle(String firstMessage) async {
    try {
      final prompt = 'Generate a concise, 4-6 word descriptive title for a chat session that starts with this message:\n\n"$firstMessage"\n\nReturn ONLY the title, no quotes, no extra text.';
      
      final response = await _model.generateContent([Content.text(prompt)]);
      final title = response.text?.trim() ?? 'New Chat';
      
      return title.replaceAll('"', '').replaceAll('Title:', '').trim();
    } catch (e) {
      // Fallback
      return firstMessage.length > 30 ? '${firstMessage.substring(0, 30)}...' : firstMessage;
    }
  }

  /// Helper to summarize older context if needed.
  Future<String> summarizeContext(List<MessageModel> oldMessages) async {
    try {
      final textContent = oldMessages.map((m) => '${m.role}: ${m.content}').join('\n\n');
      final prompt = 'Summarize the following chat history into a concise context block for a language model to remember the conversation:\n\n$textContent';
      
      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Previous conversation history summarized.';
    } catch (e) {
      return 'Summary failed.';
    }
  }
}
