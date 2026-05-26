import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/voice_service.dart';
import '../providers/chat_riverpod_provider.dart';
import '../widgets/animated_waveform_background.dart';

class VoiceChatScreen extends ConsumerStatefulWidget {
  const VoiceChatScreen({super.key});

  @override
  ConsumerState<VoiceChatScreen> createState() => _VoiceChatScreenState();
}

class _VoiceChatScreenState extends ConsumerState<VoiceChatScreen> with TickerProviderStateMixin {
  late final VoiceService _voiceService;
  
  bool _isRecording = false;
  String _transcript = '';
  StreamSubscription<String>? _sttSubscription;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _voiceService = ref.read(voiceServiceProvider);
    
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    
    _initVoiceSettings();
  }
  
  Future<void> _initVoiceSettings() async {
    await _voiceService.initTts();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _sttSubscription?.cancel();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _handlePermissionDenied() async {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Microphone Permission'),
        content: const Text('GeminiChat needs microphone access to hear your voice. Please enable it in settings.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _startRecording() async {
    try {
      HapticFeedback.mediumImpact();
      final hasPermission = await _voiceService.requestMicPermission();
      if (!hasPermission) {
        _handlePermissionDenied();
        return;
      }
      
      // Stop any ongoing speech playback
      await _voiceService.stopSpeech();

      setState(() {
        _isRecording = true;
        _transcript = 'Listening...';
      });
      _pulseCtrl.repeat(reverse: true);

      // Start actual STT streaming
      _sttSubscription = _voiceService.startListening().listen(
        (partial) {
          if (mounted && partial.isNotEmpty) {
            setState(() => _transcript = partial);
          }
        },
        onError: (err) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to transcribe audio. Please try again.')));
            _stopRecording(cancel: true);
          }
        },
      );
      
      // Concurrently start recording the audio file if you want to store it (optional, currently focusing on STT for Gemini)
      // await _voiceService.startRecordingAudio();

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        _stopRecording(cancel: true);
      }
    }
  }

  Future<void> _stopRecording({bool cancel = false}) async {
    if (!_isRecording) return;
    HapticFeedback.lightImpact();

    _sttSubscription?.cancel();
    _pulseCtrl.stop();
    _pulseCtrl.reset();
    
    setState(() {
      _isRecording = false;
    });

    try {
      final finalTranscript = await _voiceService.stopListening();
      
      if (!cancel && finalTranscript.trim().isNotEmpty) {
        setState(() => _transcript = finalTranscript);
        _sendToGemini(finalTranscript);
      } else if (!cancel) {
        setState(() => _transcript = 'Could not catch that. Please try again.');
      }
    } catch (e) {
      if (mounted && !cancel) {
         setState(() => _transcript = 'Error stopping recorder.');
      }
    }
  }
  
  Future<void> _sendToGemini(String text) async {
    // Make sure we have an active session, specifically for voice if possible
    final chatNotifier = ref.read(chatNotifierProvider.notifier);
    if (ref.read(chatNotifierProvider).activeSession == null) {
      await chatNotifier.createSession(title: 'Voice Chat', sessionType: 'voice');
    }
    
    // Clear transcript visually while sending
    setState(() => _transcript = 'Thinking...');
    
    // Listen to the chat state to read the AI response when it's done
    // In a full implementation, you might want a more sophisticated way to stream the TTS
    // as the response chunks come in, but for simplicity we'll wait for completion or read chunks.
    
    await chatNotifier.sendMessage(text);
    
    if (mounted) {
       final chatState = ref.read(chatNotifierProvider);
       if (chatState.messages.isNotEmpty) {
         final lastMsg = chatState.messages.last;
         if (lastMsg.role == 'model' && !lastMsg.isStreaming) {
           setState(() => _transcript = lastMsg.content);
           await _voiceService.speakResponse(lastMsg.content);
         }
       }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chatState = ref.watch(chatNotifierProvider);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: isDark ? AppColors.darkBgGradient : AppColors.lightBgGradient),
        child: SafeArea(
          child: Stack(
            children: [
              // 1. Animated background waveform
              Positioned.fill(
                child: AnimatedWaveformBackground(isRecording: _isRecording),
              ),
              
              // 2. UI Overlay
              Column(
                children: [
                  // ── Top bar ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppTheme.s4, vertical: AppTheme.s4),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            _voiceService.stopSpeech(); // Stop speech if user leaves
                            context.canPop() ? context.pop() : context.go(AppRouter.home);
                          },
                          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: cs.onSurface.withOpacity(0.6)),
                        ),
                        const Spacer(),
                        Text('Voice Chat', style: Theme.of(context).textTheme.titleMedium),
                        const Spacer(),
                        // Switch to text mode
                        TextButton.icon(
                          onPressed: () {
                            _voiceService.stopSpeech();
                            context.go(AppRouter.chat);
                          },
                          icon: Icon(Icons.keyboard_rounded, size: 18, color: cs.primary),
                          label: Text('Text', style: TextStyle(color: cs.primary, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(flex: 2),

                  // ── Status ──
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      _isRecording ? 'Listening…' : (chatState.isSending ? 'Gemini is thinking...' : 'Tap and hold to speak'),
                      key: ValueKey(_isRecording.toString() + chatState.isSending.toString()),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: _isRecording || chatState.isSending ? cs.primary : cs.onSurface.withOpacity(0.5),
                          ),
                    ),
                  ),
                  const Spacer(flex: 1),

                  // ── Transcript area ──
                  if (_transcript.isNotEmpty && _transcript != 'Listening…' && !chatState.isSending)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: AppTheme.s24),
                      padding: const EdgeInsets.all(AppTheme.s24),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(AppTheme.s24),
                        border: Border.all(color: cs.outlineVariant.withOpacity(0.5)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_transcript, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5), textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          // Replay button for AI response
                          if (_transcript.length > 30) // rudimentary check to see if it's likely an AI response
                            IconButton(
                              onPressed: () => _voiceService.speakResponse(_transcript),
                              icon: Icon(Icons.volume_up_rounded, color: cs.primary),
                              style: IconButton.styleFrom(backgroundColor: cs.primary.withOpacity(0.1)),
                            )
                        ],
                      ),
                    ),

                  const Spacer(flex: 2),

                  // ── Mic button ──
                  GestureDetector(
                    onLongPressStart: (_) {
                      if (!_isRecording && !chatState.isSending) _startRecording();
                    },
                    onLongPressEnd: (_) {
                      if (_isRecording) _stopRecording();
                    },
                    child: AnimatedBuilder(
                      animation: _pulseAnim,
                      builder: (_, __) {
                        return Transform.scale(
                          scale: _isRecording ? _pulseAnim.value : 1.0,
                          child: Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              gradient: chatState.isSending 
                                ? LinearGradient(colors: [cs.surfaceContainerHighest, cs.surfaceContainerHighest])
                                : (_isRecording ? AppColors.accentGradient : AppColors.primaryGradient),
                              shape: BoxShape.circle,
                              boxShadow: chatState.isSending ? null : [
                                BoxShadow(
                                  color: (_isRecording ? AppColors.cyan : AppColors.indigo).withOpacity(0.4),
                                  blurRadius: _isRecording ? 40 : 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Icon(
                              chatState.isSending 
                                ? Icons.hourglass_empty_rounded 
                                : (_isRecording ? Icons.mic_rounded : Icons.mic_none_rounded),
                              size: 36,
                              color: chatState.isSending ? cs.onSurface.withOpacity(0.5) : Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppTheme.s16),
                  Text(
                    'Hold to speak',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.35)),
                  ),
                  const SizedBox(height: AppTheme.s32),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
