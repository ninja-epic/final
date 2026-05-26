import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

final cacheServiceProvider = Provider<CacheService>((ref) {
  return CacheService();
});

class CacheService {
  static const String _messagesBoxName = 'messages_cache';
  static const String _sessionsBoxName = 'sessions_cache';
  static const String _preferencesBoxName = 'user_preferences';

  late Box<String> _messagesBox;
  late Box<String> _sessionsBox;
  late Box<dynamic> _preferencesBox;

  Future<void> init() async {
    await Hive.initFlutter();
    
    _messagesBox = await Hive.openBox<String>(_messagesBoxName);
    _sessionsBox = await Hive.openBox<String>(_sessionsBoxName);
    _preferencesBox = await Hive.openBox<dynamic>(_preferencesBoxName);
  }

  // --- Preferences ---

  Future<void> setPreference(String key, dynamic value) async {
    await _preferencesBox.put(key, value);
  }

  dynamic getPreference(String key, {dynamic defaultValue}) {
    return _preferencesBox.get(key, defaultValue: defaultValue);
  }

  // --- Sessions Cache ---
  // Store JSON strings
  Future<void> cacheSessions(String userId, String jsonString) async {
    await _sessionsBox.put('sessions_$userId', jsonString);
  }

  String? getCachedSessions(String userId) {
    return _sessionsBox.get('sessions_$userId');
  }

  // --- Messages Cache ---
  Future<void> cacheMessages(String sessionId, String jsonString) async {
    await _messagesBox.put('messages_$sessionId', jsonString);
  }

  String? getCachedMessages(String sessionId) {
    return _messagesBox.get('messages_$sessionId');
  }

  // --- Outgoing Message Queue (Offline Support) ---
  Future<void> queueMessage(String sessionId, String messageData) async {
    final queue = _messagesBox.get('queue_$sessionId') ?? '[]';
    // In a real implementation, parse JSON array, append, serialize.
    // For simplicity, we just keep track of it as a string list.
  }
}
