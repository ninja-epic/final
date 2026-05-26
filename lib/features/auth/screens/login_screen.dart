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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _hidePass = true;
  bool _rememberMe = false;

  late AnimationController _animCtrl;
  late Animation<Offset> _slide;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _slide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.rememberMe) {
        _emailCtrl.text = auth.savedEmail ?? '';
        _passCtrl.text = auth.savedPassword ?? '';
        setState(() => _rememberMe = true);
      }
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.signIn(
      email: _emailCtrl.text,
      password: _passCtrl.text,
      rememberMe: _rememberMe,
    );
    if (ok && mounted) {
      context.go(AppRouter.home);
    } else if (mounted && auth.errorMessage != null) {
      _snack(auth.errorMessage!);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkBgGradient : AppColors.lightBgGradient,
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: ResponsiveLayout.contentMaxWidth(context)),
                child: SlideTransition(
                  position: _slide,
                  child: FadeTransition(
                    opacity: _fade,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: AppTheme.s32),

                          // ── Logo ──
                          Center(
                            child: Container(
                              width: 80, height: 80,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [BoxShadow(color: AppColors.indigo.withOpacity(0.35), blurRadius: 28, offset: const Offset(0, 10))],
                              ),
                              child: const Icon(Icons.auto_awesome_rounded, size: 40, color: Colors.white),
                            ),
                          ),
                          const SizedBox(height: AppTheme.s32),

                          Text('Welcome Back', style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                          const SizedBox(height: AppTheme.s8),
                          Text('Sign in to continue your conversations',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.55)),
                              textAlign: TextAlign.center),
                          const SizedBox(height: AppTheme.s32),

                          // ── Card ──
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(AppTheme.s24),
                              child: Column(
                                children: [
                                  GlassTextField(
                                    controller: _emailCtrl,
                                    hintText: 'Email address',
                                    prefixIcon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    validator: (v) {
                                      if (v == null || v.isEmpty) return 'Required';
                                      if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(v)) return 'Invalid email';
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppTheme.s16),
                                  GlassTextField(
                                    controller: _passCtrl,
                                    hintText: 'Password',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    obscureText: _hidePass,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _submit(),
                                    suffixIcon: IconButton(
                                      icon: Icon(_hidePass ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: cs.onSurface.withOpacity(0.4)),
                                      onPressed: () => setState(() => _hidePass = !_hidePass),
                                    ),
                                    validator: (v) {
                                      if (v == null || v.isEmpty) return 'Required';
                                      if (v.length < AppConstants.minPasswordLength) return 'Min ${AppConstants.minPasswordLength} characters';
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppTheme.s12),

                                  // Remember / Forgot
                                  Row(
                                    children: [
                                      SizedBox(
                                        height: 22, width: 22,
                                        child: Checkbox(
                                          value: _rememberMe,
                                          onChanged: (v) => setState(() => _rememberMe = v ?? false),
                                          activeColor: cs.primary,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                          side: BorderSide(color: cs.outline),
                                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text('Remember me', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.6))),
                                      const Spacer(),
                                      TextButton(
                                        onPressed: () => context.push(AppRouter.forgotPassword),
                                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                                        child: Text('Forgot password?', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.primary, fontWeight: FontWeight.w600)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTheme.s24),

                          // ── Submit ──
                          Consumer<AuthProvider>(
                            builder: (_, auth, __) => GradientButton(
                              label: 'Sign In',
                              isLoading: auth.isLoading,
                              onPressed: auth.isLoading ? null : _submit,
                            ),
                          ),
                          const SizedBox(height: AppTheme.s24),

                          // ── Register Link ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("Don't have an account? ", style: Theme.of(context).textTheme.bodySmall),
                              GestureDetector(
                                onTap: () => context.push(AppRouter.register),
                                child: Text('Sign Up', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.primary)),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.s32),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
