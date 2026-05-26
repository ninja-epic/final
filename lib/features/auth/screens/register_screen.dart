import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/widgets/glass_text_field.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _hidePass = true;
  bool _hideConfirm = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.signUp(
      email: _emailCtrl.text,
      password: _passCtrl.text,
      fullName: _nameCtrl.text,
    );
    if (!mounted) return;
    if (ok && auth.status == AuthStatus.emailVerificationSent) {
      context.go('${AppRouter.emailVerification}?email=${Uri.encodeComponent(_emailCtrl.text)}');
    } else if (ok && auth.isAuthenticated) {
      context.go(AppRouter.home);
    } else if (auth.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.errorMessage!)));
    }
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
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20)),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: ResponsiveLayout.contentMaxWidth(context)),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Logo
                            Center(child: Container(
                              width: 72, height: 72,
                              decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(22),
                                boxShadow: [BoxShadow(color: AppColors.indigo.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 8))]),
                              child: const Icon(Icons.person_add_alt_1_rounded, size: 36, color: Colors.white),
                            )),
                            const SizedBox(height: AppTheme.s24),
                            Text('Create Account', style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                            const SizedBox(height: AppTheme.s8),
                            Text('Start chatting with GeminiChat AI', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.55)), textAlign: TextAlign.center),
                            const SizedBox(height: AppTheme.s24),

                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(AppTheme.s24),
                                child: Column(children: [
                                  GlassTextField(controller: _nameCtrl, hintText: 'Full name', prefixIcon: Icons.person_outline_rounded, textInputAction: TextInputAction.next,
                                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                                  const SizedBox(height: AppTheme.s16),
                                  GlassTextField(controller: _emailCtrl, hintText: 'Email address', prefixIcon: Icons.email_outlined, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next,
                                    validator: (v) {
                                      if (v == null || v.isEmpty) return 'Required';
                                      if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(v)) return 'Invalid email';
                                      return null;
                                    }),
                                  const SizedBox(height: AppTheme.s16),
                                  GlassTextField(controller: _passCtrl, hintText: 'Password', prefixIcon: Icons.lock_outline_rounded, obscureText: _hidePass, textInputAction: TextInputAction.next,
                                    suffixIcon: IconButton(icon: Icon(_hidePass ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: cs.onSurface.withOpacity(0.4)), onPressed: () => setState(() => _hidePass = !_hidePass)),
                                    validator: (v) { if (v == null || v.length < AppConstants.minPasswordLength) return 'Min ${AppConstants.minPasswordLength} chars'; return null; }),
                                  const SizedBox(height: AppTheme.s16),
                                  GlassTextField(controller: _confirmCtrl, hintText: 'Confirm password', prefixIcon: Icons.lock_outline_rounded, obscureText: _hideConfirm, textInputAction: TextInputAction.done, onSubmitted: (_) => _submit(),
                                    suffixIcon: IconButton(icon: Icon(_hideConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: cs.onSurface.withOpacity(0.4)), onPressed: () => setState(() => _hideConfirm = !_hideConfirm)),
                                    validator: (v) => v != _passCtrl.text ? 'Passwords do not match' : null),
                                ]),
                              ),
                            ),
                            const SizedBox(height: AppTheme.s24),

                            Consumer<AuthProvider>(builder: (_, auth, __) => GradientButton(label: 'Create Account', isLoading: auth.isLoading, onPressed: auth.isLoading ? null : _submit)),
                            const SizedBox(height: AppTheme.s24),

                            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Text('Already have an account? ', style: Theme.of(context).textTheme.bodySmall),
                              GestureDetector(onTap: () => context.pop(), child: Text('Sign In', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.primary))),
                            ]),
                            const SizedBox(height: AppTheme.s32),
                          ],
                        ),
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
}
