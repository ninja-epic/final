import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/voice_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../providers/chat_riverpod_provider.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/message_shimmer.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();
    _focusNode.requestFocus();
    HapticFeedback.lightImpact();
    _scrollToBottom();
    await ref.read(chatNotifierProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOnline = ref.watch(connectivityProvider);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: isDark ? AppColors.darkBgGradient : AppColors.lightBgGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(cs),
              if (!isOnline)
                Container(
                  width: double.infinity,
                  color: cs.errorContainer,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    "You're offline — showing cached chats",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onErrorContainer),
                  ),
                ),
              Expanded(child: _buildMessageList(cs)),
              _buildInput(cs, isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(ColorScheme cs) {
    final chatState = ref.watch(chatNotifierProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.s4, vertical: AppTheme.s4),
      child: Row(children: [
        IconButton(onPressed: () => context.go(AppRouter.home), icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: cs.onSurface.withOpacity(0.6))),
        const SizedBox(width: AppTheme.s4),
        Expanded(child: Text(chatState.activeSession?.title ?? 'Chat', style: Theme.of(context).textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
        // Toggle to voice
        IconButton(
          onPressed: () => context.push(AppRouter.voiceChat),
          icon: Icon(Icons.mic_rounded, size: 22, color: cs.onSurface.withOpacity(0.5)),
          tooltip: 'Voice mode',
        ),
        // New chat
        IconButton(
          onPressed: () async { await ref.read(chatNotifierProvider.notifier).createSession(); },
          icon: Icon(Icons.add_rounded, size: 22, color: cs.onSurface.withOpacity(0.5)),
          tooltip: 'New chat',
        ),
      ]),
    );
  }

  Widget _buildMessageList(ColorScheme cs) {
    final chatState = ref.watch(chatNotifierProvider);
    
    // Show error if present
    if (chatState.errorMessage != null) {
       WidgetsBinding.instance.addPostFrameCallback((_) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(
             content: Text(chatState.errorMessage!),
             action: SnackBarAction(
               label: 'Retry',
               onPressed: () {
                 final lastUser = chatState.messages.lastWhere((m) => m.role == AppConstants.roleUser);
                 ref.read(chatNotifierProvider.notifier).sendMessage(lastUser.content);
               },
             ),
           ),
         );
       });
    }

    if (chatState.isLoading && chatState.messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (chatState.messages.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.chat_bubble_outline_rounded, size: 48, color: cs.onSurface.withOpacity(0.15)),
        const SizedBox(height: AppTheme.s16),
        Text('Send a message to start', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.35))),
      ]));
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.s16, vertical: AppTheme.s12),
      itemCount: chatState.messages.length + (chatState.isSending && !chatState.messages.last.isStreaming ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= chatState.messages.length) return const MessageShimmer();
        final msg = chatState.messages[i];
        return ChatBubble(
          message: msg,
          onRegenerate: msg.role == AppConstants.roleModel && !msg.isStreaming && i == chatState.messages.length - 1
              ? () {
                  // Find the last user message and resend
                  final lastUserMsg = chatState.messages.lastWhere((m) => m.role == AppConstants.roleUser, orElse: () => msg);
                  if (lastUserMsg.role == AppConstants.roleUser) {
                    ref.read(chatNotifierProvider.notifier).sendMessage(lastUserMsg.content);
                  }
                }
              : null,
          onPlayAudio: msg.role == AppConstants.roleModel && !msg.isStreaming 
              ? () => ref.read(voiceServiceProvider).speakResponse(msg.content)
              : null,
        );
      },
    );
  }

  Widget _buildInput(ColorScheme cs, bool isDark) {
    final chatState = ref.watch(chatNotifierProvider);
    return Container(
      padding: const EdgeInsets.fromLTRB(AppTheme.s12, AppTheme.s8, AppTheme.s12, AppTheme.s12),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkSurface : AppColors.lightSurface).withOpacity(0.92),
        border: Border(top: BorderSide(color: cs.outlineVariant.withOpacity(0.3))),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Container(
            constraints: const BoxConstraints(maxHeight: 120),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceContainer : AppColors.lightSurfaceContainer,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.4)),
            ),
            child: TextField(
              controller: _msgCtrl,
              focusNode: _focusNode,
              maxLines: 5,
              minLines: 1,
              textInputAction: TextInputAction.newline,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Message GeminiChat AI…',
                hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.35)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppTheme.s8),
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            gradient: chatState.isSending ? null : AppColors.primaryGradient,
            color: chatState.isSending ? cs.surfaceContainerHighest : null,
            shape: BoxShape.circle,
            boxShadow: chatState.isSending ? null : [BoxShadow(color: AppColors.indigo.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: IconButton(
            onPressed: chatState.isSending ? null : _send,
            icon: Icon(chatState.isSending ? Icons.hourglass_top_rounded : Icons.arrow_upward_rounded, color: Colors.white, size: 22),
          ),
        ),
      ]),
    );
  }
}
