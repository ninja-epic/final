import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

final voiceServiceProvider = Provider<VoiceService>((ref) {
  return VoiceService();
});

class VoiceService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  bool _isSttInitialized = false;

  // --- 1. STT (Speech to Text) ---

  Future<bool> requestMicPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<void> _initStt() async {
    if (_isSttInitialized) return;
    final hasPermission = await requestMicPermission();
    if (!hasPermission) throw Exception('Microphone permission denied');
    
    _isSttInitialized = await _speech.initialize(
      onError: (error) => print('STT Error: $error'),
      onStatus: (status) => print('STT Status: $status'),
    );
  }

  Stream<String> startListening() async* {
    await _initStt();
    if (!_isSttInitialized) throw Exception('STT not initialized');

    String partialResult = '';
    _speech.listen(
      onResult: (result) {
        partialResult = result.recognizedWords;
      },
      localeId: 'en_US', // Can be auto-detected, but hardcoding for consistent behavior right now
      cancelOnError: true,
      partialResults: true,
    );

    // Yield results periodically while listening
    while (_speech.isListening) {
      await Future.delayed(const Duration(milliseconds: 100));
      yield partialResult;
    }
  }

  Future<String> stopListening() async {
    await _speech.stop();
    return _speech.lastRecognizedWords;
  }

  // --- 2. TTS (Text to Speech) ---

  Future<void> initTts({double rate = 0.5, double pitch = 1.0, double volume = 1.0}) async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(rate);
    await _tts.setPitch(pitch);
    await _tts.setVolume(volume);
    
    // Attempt to set a high-quality voice if available
    final voices = await _tts.getVoices;
    if (voices is List) {
       try {
         final englishVoices = voices.where((v) => v.toString().contains('en-') || v.toString().contains('en_')).toList();
         if (englishVoices.isNotEmpty) {
           // We try to pick a nice-sounding network voice, but fallback is okay
           await _tts.setVoice({"name": englishVoices.first["name"], "locale": englishVoices.first["locale"]});
         }
       } catch(e) {}
    }
  }

  Future<void> speakResponse(String text) async {
    await _tts.speak(text);
  }

  Future<void> pauseSpeech() async {
    await _tts.pause();
  }

  Future<void> stopSpeech() async {
    await _tts.stop();
  }
  
  // Set handler to highlight words as they are spoken
  void setProgressHandler(Function(String text, int start, int end, String word) handler) {
    _tts.setProgressHandler(handler);
  }

  // --- 3. Audio Recording & Storage ---

  Future<String> _getTempFilePath() async {
    final dir = await getTemporaryDirectory();
    final uuid = const Uuid().v4();
    return '${dir.path}/$uuid.m4a';
  }

  Future<void> startRecordingAudio() async {
    final hasPermission = await requestMicPermission();
    if (!hasPermission) throw Exception('Microphone permission denied');
    
    final path = await _getTempFilePath();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
  }

  Future<File?> stopRecordingAudio() async {
    final path = await _recorder.stop();
    if (path != null) {
      return File(path);
    }
    return null;
  }

  Future<String> uploadToSupabase(File audioFile, String sessionId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not logged in');

    final uuid = const Uuid().v4();
    final fileName = 'voice-messages/$userId/$sessionId/$uuid.m4a';

    await _supabase.storage.from('chat_audio').upload(
      fileName,
      audioFile,
      fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
    );

    return _supabase.storage.from('chat_audio').getPublicUrl(fileName);
  }

  Future<void> playAudio(String url) async {
    await _audioPlayer.play(UrlSource(url));
  }

  Future<void> stopAudio() async {
    await _audioPlayer.stop();
  }
  
  void dispose() {
    _recorder.dispose();
    _audioPlayer.dispose();
    _tts.stop();
  }
}
