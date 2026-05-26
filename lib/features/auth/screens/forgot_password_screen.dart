import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/widgets/glass_text_field.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.resetPassword(email: _emailCtrl.text);
    if (ok && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: isDark ? AppColors.darkBgGradient : AppColors.lightBgGradient),
        child: SafeArea(
          child: Column(children: [
            Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20))),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: ResponsiveLayout.contentMaxWidth(context)),
                    child: _sent ? _buildSuccess() : _buildForm(),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final cs = Theme.of(context).colorScheme;
    return Form(
      key: _formKey,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: Container(width: 80, height: 80, decoration: BoxDecoration(color: cs.primary.withOpacity(0.12), shape: BoxShape.circle), child: Icon(Icons.lock_reset_rounded, size: 40, color: cs.primary))),
        const SizedBox(height: AppTheme.s24),
        Text('Reset Password', style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: AppTheme.s8),
        Text('Enter your email to receive a reset link', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.55)), textAlign: TextAlign.center),
        const SizedBox(height: AppTheme.s32),
        Card(child: Padding(padding: const EdgeInsets.all(AppTheme.s24), child: GlassTextField(controller: _emailCtrl, hintText: 'Email address', prefixIcon: Icons.email_outlined, keyboardType: TextInputType.emailAddress,
          validator: (v) { if (v == null || v.isEmpty) return 'Required'; if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(v)) return 'Invalid email'; return null; }))),
        const SizedBox(height: AppTheme.s24),
        Consumer<AuthProvider>(builder: (_, auth, __) => GradientButton(label: 'Send Reset Link', isLoading: auth.isLoading, onPressed: auth.isLoading ? null : _submit)),
      ]),
    );
  }

  Widget _buildSuccess() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 96, height: 96, decoration: BoxDecoration(color: AppColors.emerald.withOpacity(0.12), shape: BoxShape.circle), child: const Icon(Icons.check_circle_outline_rounded, size: 48, color: AppColors.emerald)),
      const SizedBox(height: AppTheme.s24),
      Text('Email Sent!', style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
      const SizedBox(height: AppTheme.s12),
      Text('Check your inbox for the password reset link.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.55)), textAlign: TextAlign.center),
      const SizedBox(height: AppTheme.s32),
      GradientButton(label: 'Back to Login', onPressed: () => context.go(AppRouter.login)),
    ]);
  }
}
