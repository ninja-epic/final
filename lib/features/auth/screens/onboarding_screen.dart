import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/gradient_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _currentPage = 0;

  static const _slides = [
    _SlideData(
      icon: Icons.auto_awesome_rounded,
      title: 'Powered by Gemini',
      subtitle: 'Experience Google\'s most advanced AI model with real-time streaming responses and context-aware conversations.',
      gradient: AppColors.primaryGradient,
    ),
    _SlideData(
      icon: Icons.chat_rounded,
      title: 'Text & Voice Chat',
      subtitle: 'Switch seamlessly between typing and speaking. Your conversations are saved and organized automatically.',
      gradient: AppColors.accentGradient,
    ),
    _SlideData(
      icon: Icons.shield_rounded,
      title: 'Private & Secure',
      subtitle: 'Your data is protected with row-level security. Only you can access your conversations and profile.',
      gradient: LinearGradient(
        colors: [AppColors.emerald, Color(0xFF00B4D8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
  ];

  Future<void> _complete() async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'onboarded', value: 'true');
    if (mounted) context.go(AppRouter.login);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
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
          child: Column(
            children: [
              // Skip button
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8, top: 8),
                  child: TextButton(
                    onPressed: _complete,
                    child: Text('Skip', style: TextStyle(color: cs.onSurface.withOpacity(0.5))),
                  ),
                ),
              ),

              // Page view
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (context, i) => _buildSlide(context, _slides[i]),
                ),
              ),

              // Page indicator
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.s24),
                child: SmoothPageIndicator(
                  controller: _pageCtrl,
                  count: _slides.length,
                  effect: WormEffect(
                    dotWidth: 10,
                    dotHeight: 10,
                    spacing: 12,
                    activeDotColor: cs.primary,
                    dotColor: cs.onSurface.withOpacity(0.15),
                  ),
                ),
              ),

              // CTA button
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                child: GradientButton(
                  label: _currentPage == _slides.length - 1 ? 'Get Started' : 'Next',
                  icon: _currentPage == _slides.length - 1 ? Icons.arrow_forward_rounded : null,
                  onPressed: () {
                    if (_currentPage < _slides.length - 1) {
                      _pageCtrl.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
                    } else {
                      _complete();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(BuildContext context, _SlideData slide) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration container
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              gradient: slide.gradient,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: AppColors.indigo.withOpacity(0.3),
                  blurRadius: 40,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Icon(slide.icon, size: 64, color: Colors.white),
          ),
          const SizedBox(height: 48),
          Text(
            slide.title,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            slide.subtitle,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: cs.onSurface.withOpacity(0.6),
                  height: 1.6,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SlideData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Gradient gradient;
  const _SlideData({required this.icon, required this.title, required this.subtitle, required this.gradient});
}
