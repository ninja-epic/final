import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cache_service.dart';

final preferencesProvider = StateNotifierProvider<PreferencesNotifier, UserPreferences>((ref) {
  final cache = ref.watch(cacheServiceProvider);
  return PreferencesNotifier(cache);
});

class UserPreferences {
  final String themeMode;
  final double ttsRate;
  final double ttsPitch;
  final bool autoPlayResponses;
  final bool autoSendVoice;

  const UserPreferences({
    this.themeMode = 'system',
    this.ttsRate = 0.5,
    this.ttsPitch = 1.0,
    this.autoPlayResponses = true,
    this.autoSendVoice = true,
  });

  UserPreferences copyWith({
    String? themeMode,
    double? ttsRate,
    double? ttsPitch,
    bool? autoPlayResponses,
    bool? autoSendVoice,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      ttsRate: ttsRate ?? this.ttsRate,
      ttsPitch: ttsPitch ?? this.ttsPitch,
      autoPlayResponses: autoPlayResponses ?? this.autoPlayResponses,
      autoSendVoice: autoSendVoice ?? this.autoSendVoice,
    );
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      themeMode: json['theme_mode'] ?? 'system',
      ttsRate: (json['tts_rate'] ?? 0.5).toDouble(),
      ttsPitch: (json['tts_pitch'] ?? 1.0).toDouble(),
      autoPlayResponses: json['auto_play_responses'] ?? true,
      autoSendVoice: json['auto_send_voice'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'theme_mode': themeMode,
      'tts_rate': ttsRate,
      'tts_pitch': ttsPitch,
      'auto_play_responses': autoPlayResponses,
      'auto_send_voice': autoSendVoice,
    };
  }
}

class PreferencesNotifier extends StateNotifier<UserPreferences> {
  final CacheService _cache;
  final SupabaseClient _supabase = Supabase.instance.client;

  PreferencesNotifier(this._cache) : super(const UserPreferences()) {
    _loadLocal();
    _syncWithSupabase();
  }

  void _loadLocal() {
    final theme = _cache.getPreference('theme_mode', defaultValue: 'system');
    final rate = _cache.getPreference('tts_rate', defaultValue: 0.5);
    final pitch = _cache.getPreference('tts_pitch', defaultValue: 1.0);
    final autoPlay = _cache.getPreference('auto_play_responses', defaultValue: true);
    final autoSend = _cache.getPreference('auto_send_voice', defaultValue: true);

    state = UserPreferences(
      themeMode: theme,
      ttsRate: rate,
      ttsPitch: pitch,
      autoPlayResponses: autoPlay,
      autoSendVoice: autoSend,
    );
  }

  Future<void> _syncWithSupabase() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      // In a real app, you'd fetch from a `user_settings` table. 
      // For now, we assume local preference drives the changes, but could be fetched here.
    } catch (e) {
      print('Supabase sync error: $e');
    }
  }

  Future<void> updatePreferences(UserPreferences prefs) async {
    state = prefs;

    // Cache locally
    await _cache.setPreference('theme_mode', prefs.themeMode);
    await _cache.setPreference('tts_rate', prefs.ttsRate);
    await _cache.setPreference('tts_pitch', prefs.ttsPitch);
    await _cache.setPreference('auto_play_responses', prefs.autoPlayResponses);
    await _cache.setPreference('auto_send_voice', prefs.autoSendVoice);

    // Sync to remote
    final user = _supabase.auth.currentUser;
    if (user != null) {
       // e.g. await _supabase.from('user_settings').upsert({'user_id': user.id, ...prefs.toJson()});
    }
  }
}
