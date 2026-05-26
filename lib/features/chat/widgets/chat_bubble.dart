import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/models/message_model.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class ChatBubble extends StatelessWidget {
  final MessageModel message;
  final VoidCallback? onRegenerate;
  final VoidCallback? onPlayAudio;

  const ChatBubble({super.key, required this.message, this.onRegenerate, this.onPlayAudio});

  bool get _isUser => message.role == AppConstants.roleUser;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final timeStr = DateFormat('h:mm a').format(message.createdAt.toLocal());

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.s4),
      child: Row(
        mainAxisAlignment: _isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isUser) _avatar(cs, isDark),
          if (!_isUser) const SizedBox(width: 10),
          Flexible(child: Column(
            crossAxisAlignment: _isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              _bubble(context, cs, isDark),
              const SizedBox(height: 3),
              // Timestamp + actions row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(timeStr, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.onSurface.withOpacity(0.3), fontSize: 10)),
                    if (!_isUser && !message.isStreaming) ...[
                      const SizedBox(width: 10),
                      if (onPlayAudio != null) ...[
                        _iconBtn(Icons.volume_up_rounded, 'Play Audio', onPlayAudio!, cs),
                        const SizedBox(width: 6),
                      ],
                      _iconBtn(Icons.copy_rounded, 'Copy', () {
                        HapticFeedback.lightImpact();
                        Clipboard.setData(ClipboardData(text: message.content));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied'), duration: Duration(seconds: 1)));
                      }, cs),
                      if (onRegenerate != null) ...[
                        const SizedBox(width: 6),
                        _iconBtn(Icons.refresh_rounded, 'Regenerate', () {
                          HapticFeedback.lightImpact();
                          onRegenerate!();
                        }, cs),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          )),
          if (_isUser) const SizedBox(width: 10),
          if (_isUser) _avatar(cs, isDark),
        ],
      ),
    );
  }

  Widget _avatar(ColorScheme cs, bool isDark) {
    return Container(
      width: 32, height: 32,
      decoration: BoxDecoration(
        gradient: _isUser ? null : AppColors.primaryGradient,
        color: _isUser ? cs.primary.withOpacity(isDark ? 0.2 : 0.1) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        _isUser ? Icons.person_rounded : Icons.auto_awesome_rounded,
        size: 16, color: _isUser ? cs.primary : Colors.white,
      ),
    );
  }

  Widget _bubble(BuildContext context, ColorScheme cs, bool isDark) {
    final bgColor = _isUser
        ? (isDark ? AppColors.darkUserBubble : AppColors.lightUserBubble)
        : (isDark ? AppColors.darkModelBubble : AppColors.lightModelBubble);

    final textColor = _isUser ? Colors.white : cs.onSurface;

    return Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.s16, vertical: AppTheme.s12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(_isUser ? 18 : 4),
          bottomRight: Radius.circular(_isUser ? 4 : 18),
        ),
        border: _isUser ? null : Border.all(color: cs.outlineVariant.withOpacity(0.5)),
      ),
      child: _isUser
          ? Text(message.content, style: TextStyle(color: textColor, fontSize: 15, height: 1.5))
          : MarkdownBody(
              data: message.content.isEmpty && message.isStreaming ? '●●●' : message.content,
              selectable: true,
              styleSheet: MarkdownStyleSheet(
                p: TextStyle(color: textColor, fontSize: 15, height: 1.55),
                code: TextStyle(color: AppColors.cyan, backgroundColor: isDark ? AppColors.darkBg : AppColors.lightSurfaceContainer, fontSize: 13),
                codeblockDecoration: BoxDecoration(color: isDark ? AppColors.darkBg : AppColors.lightSurfaceContainer, borderRadius: BorderRadius.circular(8)),
                h1: TextStyle(color: textColor, fontSize: 22, fontWeight: FontWeight.w700),
                h2: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w600),
                h3: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
                listBullet: TextStyle(color: cs.onSurface.withOpacity(0.6)),
                a: const TextStyle(color: AppColors.cyan, decoration: TextDecoration.underline),
                blockquoteDecoration: BoxDecoration(border: Border(left: BorderSide(color: cs.primary.withOpacity(0.4), width: 3)), color: cs.primary.withOpacity(0.05)),
              ),
            ),
    );
  }

  Widget _iconBtn(IconData icon, String tooltip, VoidCallback onTap, ColorScheme cs) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(padding: const EdgeInsets.all(4), child: Icon(icon, size: 14, color: cs.onSurface.withOpacity(0.3))),
      ),
    );
  }
}
