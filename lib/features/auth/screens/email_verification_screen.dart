import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../providers/auth_provider.dart';

class EmailVerificationScreen extends StatelessWidget {
  final String email;
  const EmailVerificationScreen({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: isDark ? AppColors.darkBgGradient : AppColors.lightBgGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96, height: 96,
                  decoration: BoxDecoration(color: cs.primary.withOpacity(0.12), shape: BoxShape.circle),
                  child: Icon(Icons.mark_email_read_outlined, size: 48, color: cs.primary),
                ),
                const SizedBox(height: AppTheme.s32),
                Text('Check Your Email', style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: AppTheme.s12),
                Text('We sent a verification link to\n$email',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.55)),
                    textAlign: TextAlign.center),
                const SizedBox(height: AppTheme.s32),
                GradientButton(label: 'Back to Login', onPressed: () => context.go(AppRouter.login)),
                const SizedBox(height: AppTheme.s16),
                TextButton(
                  onPressed: () => context.read<AuthProvider>().resendVerification(email: email),
                  child: const Text('Resend Email'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
