import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../auth/providers/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  bool _editingName = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      _nameCtrl.text = auth.profile?.fullName ?? '';
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile(fullName: _nameCtrl.text.trim());
    if (mounted) {
      setState(() => _editingName = false);
      if (ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name updated')));
    }
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AuthProvider>().signOut();
              if (mounted) context.go(AppRouter.login);
            },
            child: Text('Sign Out', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text('This action is permanent and cannot be undone. All your data will be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // NOTE: Account deletion requires a Supabase Edge Function or server-side logic.
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please contact support for account deletion.')));
            },
            child: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: isDark ? AppColors.darkBgGradient : AppColors.lightBgGradient),
        child: SafeArea(
          child: Column(
            children: [
              // App bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.s4, vertical: AppTheme.s4),
                child: Row(children: [
                  IconButton(onPressed: () => context.canPop() ? context.pop() : context.go(AppRouter.home), icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: cs.onSurface.withOpacity(0.6))),
                  const Spacer(),
                  Text('Profile', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  const SizedBox(width: 48),
                ]),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.s24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: ResponsiveLayout.contentMaxWidth(context)),
                      child: Consumer<AuthProvider>(
                        builder: (_, auth, __) {
                          final profile = auth.profile;
                          final initial = (profile?.fullName ?? 'U').isNotEmpty ? (profile!.fullName)[0].toUpperCase() : 'U';

                          return Column(
                            children: [
                              const SizedBox(height: AppTheme.s24),

                              // ── Avatar ──
                              Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 52,
                                    backgroundColor: cs.primary.withOpacity(0.12),
                                    backgroundImage: profile?.avatarUrl != null ? NetworkImage(profile!.avatarUrl!) : null,
                                    child: profile?.avatarUrl == null
                                        ? Text(initial, style: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: cs.primary))
                                        : null,
                                  ),
                                  Positioned(
                                    bottom: 0, right: 0,
                                    child: Container(
                                      width: 34, height: 34,
                                      decoration: BoxDecoration(
                                        color: cs.primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: isDark ? AppColors.darkBg : AppColors.lightBg, width: 3),
                                      ),
                                      child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppTheme.s16),

                              // ── Name ──
                              if (_editingName) ...[
                                Row(children: [
                                  Expanded(child: TextField(controller: _nameCtrl, autofocus: true, decoration: const InputDecoration(hintText: 'Full name'))),
                                  const SizedBox(width: AppTheme.s8),
                                  IconButton.filled(onPressed: _saveName, icon: const Icon(Icons.check_rounded, size: 20)),
                                  IconButton(onPressed: () => setState(() => _editingName = false), icon: Icon(Icons.close_rounded, size: 20, color: cs.onSurface.withOpacity(0.5))),
                                ]),
                              ] else ...[
                                GestureDetector(
                                  onTap: () => setState(() => _editingName = true),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    Text(profile?.fullName ?? 'User', style: Theme.of(context).textTheme.headlineSmall),
                                    const SizedBox(width: AppTheme.s8),
                                    Icon(Icons.edit_rounded, size: 16, color: cs.onSurface.withOpacity(0.35)),
                                  ]),
                                ),
                              ],
                              const SizedBox(height: AppTheme.s4),
                              Text(profile?.email ?? '', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.5))),
                              const SizedBox(height: AppTheme.s32),

                              // ── Settings section ──
                              _sectionLabel('Preferences'),
                              const SizedBox(height: AppTheme.s8),
                              Card(
                                child: Column(children: [
                                  // Theme toggle
                                  Consumer<ThemeProvider>(builder: (_, theme, __) => ListTile(
                                    leading: Icon(theme.themeIcon, color: cs.primary),
                                    title: const Text('App Theme'),
                                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                      Text(theme.themeLabel, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.5))),
                                      const SizedBox(width: 4),
                                      Icon(Icons.chevron_right_rounded, color: cs.onSurface.withOpacity(0.3)),
                                    ]),
                                    onTap: () => _showThemePicker(context),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
                                  )),
                                ]),
                              ),
                              const SizedBox(height: AppTheme.s24),

                              // ── Account section ──
                              _sectionLabel('Account'),
                              const SizedBox(height: AppTheme.s8),
                              Card(
                                child: Column(children: [
                                  ListTile(
                                    leading: Icon(Icons.logout_rounded, color: cs.onSurface.withOpacity(0.6)),
                                    title: const Text('Sign Out'),
                                    onTap: _confirmSignOut,
                                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                                  ),
                                  const Divider(height: 1, indent: 56),
                                  ListTile(
                                    leading: Icon(Icons.delete_forever_rounded, color: cs.error),
                                    title: Text('Delete Account', style: TextStyle(color: cs.error)),
                                    onTap: _confirmDeleteAccount,
                                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(24))),
                                  ),
                                ]),
                              ),
                              const SizedBox(height: AppTheme.s32),

                              // App version
                              Text('GeminiChat AI v1.0.0', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.25))),
                              const SizedBox(height: AppTheme.s24),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), letterSpacing: 0.8)),
    );
  }

  void _showThemePicker(BuildContext context) {
    final themeProvider = context.read<ThemeProvider>();
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.s16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).colorScheme.outlineVariant, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: AppTheme.s16),
          ListTile(leading: const Icon(Icons.brightness_auto_rounded), title: const Text('System'), trailing: themeProvider.themeMode == ThemeMode.system ? Icon(Icons.check_rounded, color: Theme.of(context).colorScheme.primary) : null,
            onTap: () { themeProvider.setThemeMode(ThemeMode.system); Navigator.pop(context); }),
          ListTile(leading: const Icon(Icons.light_mode_rounded), title: const Text('Light'), trailing: themeProvider.themeMode == ThemeMode.light ? Icon(Icons.check_rounded, color: Theme.of(context).colorScheme.primary) : null,
            onTap: () { themeProvider.setThemeMode(ThemeMode.light); Navigator.pop(context); }),
          ListTile(leading: const Icon(Icons.dark_mode_rounded), title: const Text('Dark'), trailing: themeProvider.themeMode == ThemeMode.dark ? Icon(Icons.check_rounded, color: Theme.of(context).colorScheme.primary) : null,
            onTap: () { themeProvider.setThemeMode(ThemeMode.dark); Navigator.pop(context); }),
        ]),
      ),
    );
  }
}
