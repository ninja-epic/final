import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/chat_riverpod_provider.dart';
import '../widgets/session_drawer.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    // Sessions list is loaded via FutureProvider, no explicit init needed here
  }

  Future<void> _newChat() async {
    await ref.read(chatNotifierProvider.notifier).createSession();
    if (mounted && ref.read(chatNotifierProvider).activeSession != null) {
      _scaffoldKey.currentState?.closeDrawer();
      context.push(AppRouter.chat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = !ResponsiveLayout.isPhone(context);

    // Tablet/desktop: permanent side panel + content
    if (isWide) {
      return Scaffold(
        key: _scaffoldKey,
        body: Row(
          children: [
            SizedBox(width: 320, child: SessionDrawer(embedded: true, onChatSelected: () => context.push(AppRouter.chat))),
            const VerticalDivider(width: 1),
            Expanded(child: _buildContent()),
          ],
        ),
        floatingActionButton: _buildFab(),
      );
    }

    // Phone: drawer
    return Scaffold(
      key: _scaffoldKey,
      drawer: SessionDrawer(onChatSelected: () {
        Navigator.pop(context); // close drawer
        context.push(AppRouter.chat);
      }),
      body: _buildContent(),
      floatingActionButton: _buildFab(),
    );
  }

  Widget _buildFab() {
    return FloatingActionButton.extended(
      onPressed: _newChat,
      icon: const Icon(Icons.add_rounded),
      label: const Text('New Chat'),
    );
  }

  Widget _buildContent() {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.read<AuthProvider>();
    final firstName = (auth.profile?.fullName ?? 'there').split(' ').first;
    final isOnline = ref.watch(connectivityProvider);

    return Container(
      decoration: BoxDecoration(gradient: isDark ? AppColors.darkBgGradient : AppColors.lightBgGradient),
      child: SafeArea(
        child: Column(
          children: [
            // ── App bar ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.s8, vertical: AppTheme.s4),
              child: Row(
                children: [
                  if (ResponsiveLayout.isPhone(context))
                    IconButton(onPressed: () => _scaffoldKey.currentState?.openDrawer(), icon: Icon(Icons.menu_rounded, color: cs.onSurface.withOpacity(0.6))),
                  const Spacer(),
                  Text('GeminiChat AI', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  // Profile avatar
                  GestureDetector(
                    onTap: () => context.push(AppRouter.profile),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: cs.primary.withOpacity(0.15),
                      child: Text(
                        firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U',
                        style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.s8),
                ],
              ),
            ),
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

            // ── Welcome ──
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.s32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 100, height: 100,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [BoxShadow(color: AppColors.indigo.withOpacity(0.3), blurRadius: 36, offset: const Offset(0, 14))],
                        ),
                        child: const Icon(Icons.auto_awesome_rounded, size: 50, color: Colors.white),
                      ),
                      const SizedBox(height: AppTheme.s32),
                      Text('Hello, $firstName!', style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: AppTheme.s12),
                      Text('How can I help you today?', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.onSurface.withOpacity(0.55)), textAlign: TextAlign.center),
                      const SizedBox(height: AppTheme.s32),

                      // Suggestion chips
                      Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                        _chip(context, '✍️ Write a story'),
                        _chip(context, '💡 Explain a concept'),
                        _chip(context, '🧑‍💻 Debug my code'),
                        _chip(context, '📊 Analyze data'),
                      ]),
                      const SizedBox(height: AppTheme.s32),

                      // Voice chat link
                      OutlinedButton.icon(
                        onPressed: () => context.push(AppRouter.voiceChat),
                        icon: const Icon(Icons.mic_rounded),
                        label: const Text('Start Voice Chat'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, String label) {
    return ActionChip(
      label: Text(label, style: Theme.of(context).textTheme.bodySmall),
      onPressed: () async {
        await _newChat();
        if (mounted) {
          ref.read(chatNotifierProvider.notifier).sendMessage(label.replaceAll(RegExp(r'[\u{1F300}-\u{1FAD6}]', unicode: true), '').trim());
        }
      },
    );
  }
}
