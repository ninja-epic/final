import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart' as p;

import '../../../core/models/chat_session_model.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/chat_riverpod_provider.dart';

class SessionDrawer extends ConsumerStatefulWidget {
  final bool embedded;
  final VoidCallback? onChatSelected;

  const SessionDrawer({super.key, this.embedded = false, this.onChatSelected});

  @override
  ConsumerState<SessionDrawer> createState() => _SessionDrawerState();
}

class _SessionDrawerState extends ConsumerState<SessionDrawer> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Date grouping logic ──
  Map<String, List<ChatSessionModel>> _groupSessions(List<ChatSessionModel> sessions) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final last7 = today.subtract(const Duration(days: 7));
    final last30 = today.subtract(const Duration(days: 30));

    final groups = <String, List<ChatSessionModel>>{};

    for (final s in sessions) {
      final d = s.updatedAt.toLocal();
      final day = DateTime(d.year, d.month, d.day);

      String label;
      if (day == today) {
        label = 'Today';
      } else if (day == yesterday) {
        label = 'Yesterday';
      } else if (day.isAfter(last7)) {
        label = 'Last 7 Days';
      } else if (day.isAfter(last30)) {
        label = 'Last 30 Days';
      } else {
        label = DateFormat('MMMM yyyy').format(d);
      }

      groups.putIfAbsent(label, () => []).add(s);
    }
    return groups;
  }

  List<ChatSessionModel> _filtered(List<ChatSessionModel> all) {
    if (_searchQuery.isEmpty) return all;
    return all.where((s) => s.title.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget content = Column(
      children: [
        _buildHeader(context),
        const Divider(height: 1),

        // ── Search bar ──
        Padding(
          padding: const EdgeInsets.fromLTRB(AppTheme.s12, AppTheme.s12, AppTheme.s12, AppTheme.s4),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            style: Theme.of(context).textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Search chats…',
              prefixIcon: Icon(Icons.search_rounded, size: 20, color: cs.onSurface.withOpacity(0.4)),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(icon: Icon(Icons.close_rounded, size: 18, color: cs.onSurface.withOpacity(0.4)), onPressed: () { _searchCtrl.clear(); setState(() => _searchQuery = ''); })
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              isDense: true,
            ),
          ),
        ),

        // ── New chat button ──
        _buildNewChatButton(context),
        const SizedBox(height: AppTheme.s4),

        // ── Session list ──
        Expanded(child: _buildSessionList(context)),

        const Divider(height: 1),
        _buildFooter(context),
      ],
    );

    if (widget.embedded) {
      return Material(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        child: SafeArea(child: content),
      );
    }

    return Drawer(child: SafeArea(child: content));
  }

  Widget _buildHeader(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, AppTheme.s16, AppTheme.s16, AppTheme.s16),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: AppTheme.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('GeminiChat AI', style: Theme.of(context).textTheme.titleSmall),
              p.Consumer<AuthProvider>(builder: (_, auth, __) => Text(auth.profile?.email ?? '', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.45)), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildNewChatButton(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.s12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await ref.read(chatNotifierProvider.notifier).createSession();
            if (mounted) widget.onChatSelected?.call();
          },
          borderRadius: BorderRadius.circular(AppTheme.s12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.s16, vertical: AppTheme.s12),
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(AppTheme.s12),
            ),
            child: Row(children: [
              Icon(Icons.add_rounded, color: cs.onSurface.withOpacity(0.6), size: 20),
              const SizedBox(width: AppTheme.s12),
              Text('New Chat', style: Theme.of(context).textTheme.titleSmall),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionList(BuildContext context) {
    final sessionsAsyncValue = ref.watch(sessionsProvider);
    final chatState = ref.watch(chatNotifierProvider);

    return sessionsAsyncValue.when(
      data: (sessions) {
        final filtered = _filtered(sessions);
        if (filtered.isEmpty) {
          return Center(child: Text(
            _searchQuery.isNotEmpty ? 'No results' : 'No conversations yet',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.35)),
          ));
        }

        final groups = _groupSessions(filtered);
        final cs = Theme.of(context).colorScheme;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.s8, vertical: AppTheme.s4),
          children: groups.entries.expand((entry) {
            return [
              // Group label
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.s12, AppTheme.s16, AppTheme.s12, AppTheme.s4),
                child: Text(entry.key, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.onSurface.withOpacity(0.4), letterSpacing: 0.8)),
              ),
              // Sessions
              ...entry.value.map((session) {
                final isActive = chatState.activeSession?.id == session.id;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Material(
                    color: isActive ? cs.primary.withOpacity(0.1) : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.s12),
                    child: Dismissible(
                      key: ValueKey(session.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: cs.errorContainer,
                          borderRadius: BorderRadius.circular(AppTheme.s12),
                        ),
                        child: Icon(Icons.delete_outline_rounded, color: cs.onErrorContainer),
                      ),
                      confirmDismiss: (direction) async {
                        return await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Chat'),
                            content: const Text('Are you sure you want to delete this chat session?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Delete', style: TextStyle(color: cs.error))),
                            ],
                          ),
                        ) ?? false;
                      },
                      onDismissed: (direction) {
                        ref.read(chatNotifierProvider.notifier).deleteSession(session.id);
                      },
                      child: InkWell(
                        onTap: () {
                          ref.read(chatNotifierProvider.notifier).selectSession(session);
                          widget.onChatSelected?.call();
                        },
                        onLongPress: () => _showOptions(context, session),
                        borderRadius: BorderRadius.circular(AppTheme.s12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: AppTheme.s12),
                          child: Row(children: [
                            Icon(
                              session.sessionType == 'voice' ? Icons.mic_rounded : Icons.chat_bubble_outline_rounded,
                              size: 16, color: isActive ? cs.primary : cs.onSurface.withOpacity(0.35),
                            ),
                            const SizedBox(width: AppTheme.s12),
                            Expanded(child: Text(
                              session.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: isActive ? cs.onSurface : cs.onSurface.withOpacity(0.7),
                                fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                              ),
                            )),
                          ]),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ];
          }).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  void _showOptions(BuildContext ctx, ChatSessionModel session) {
    final cs = Theme.of(ctx).colorScheme;
    showModalBottomSheet(context: ctx, builder: (_) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.s16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: AppTheme.s16),
        ListTile(leading: const Icon(Icons.edit_rounded), title: const Text('Rename'), onTap: () { Navigator.pop(ctx); _showRename(ctx, session); }),
        ListTile(leading: Icon(Icons.delete_outline_rounded, color: cs.error), title: Text('Delete', style: TextStyle(color: cs.error)), onTap: () { Navigator.pop(ctx); ref.read(chatNotifierProvider.notifier).deleteSession(session.id); }),
      ]),
    ));
  }

  void _showRename(BuildContext ctx, ChatSessionModel session) {
    final ctrl = TextEditingController(text: session.title);
    showDialog(context: ctx, builder: (_) => AlertDialog(
      title: const Text('Rename Chat'),
      content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'Chat title')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(onPressed: () { if (ctrl.text.trim().isNotEmpty) ref.read(chatNotifierProvider.notifier).renameSession(session.id, ctrl.text.trim()); Navigator.pop(ctx); }, child: const Text('Save')),
      ],
    ));
  }

  Widget _buildFooter(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return p.Consumer<AuthProvider>(builder: (_, auth, __) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.s12, vertical: AppTheme.s12),
      child: InkWell(
        onTap: () => context.push(AppRouter.profile),
        borderRadius: BorderRadius.circular(AppTheme.s12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: AppTheme.s12),
          child: Row(children: [
            CircleAvatar(radius: 16, backgroundColor: cs.primary.withOpacity(0.12),
              child: Text((auth.profile?.fullName ?? 'U').substring(0, 1).toUpperCase(), style: TextStyle(color: cs.primary, fontSize: 14, fontWeight: FontWeight.w600))),
            const SizedBox(width: AppTheme.s12),
            Expanded(child: Text(auth.profile?.fullName ?? 'User', style: Theme.of(context).textTheme.titleSmall, overflow: TextOverflow.ellipsis)),
            Icon(Icons.settings_outlined, size: 18, color: cs.onSurface.withOpacity(0.4)),
          ]),
        ),
      ),
    ));
  }
}
