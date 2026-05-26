import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/email_verification_screen.dart';
import '../../features/chat/screens/home_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/chat/screens/voice_chat_screen.dart';
import '../../features/profile/screens/profile_screen.dart';

class AppRouter {
  AppRouter._();

  static final rootNavigatorKey = GlobalKey<NavigatorState>();

  // ── Route names ──
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String emailVerification = '/email-verification';
  static const String home = '/home';
  static const String chat = '/chat';
  static const String voiceChat = '/voice-chat';
  static const String profile = '/profile';

  // ── Custom transition ──
  static CustomTransitionPage _fadeSlide(GoRouterState state, Widget child) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 350),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        final slide = Tween<Offset>(
          begin: const Offset(0.03, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

        return FadeTransition(
          opacity: fade,
          child: SlideTransition(position: slide, child: child),
        );
      },
    );
  }

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: splash,
    routes: [
      GoRoute(
        path: splash,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const SplashScreen()),
      ),
      GoRoute(
        path: onboarding,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: login,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const LoginScreen()),
      ),
      GoRoute(
        path: register,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const RegisterScreen()),
      ),
      GoRoute(
        path: forgotPassword,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const ForgotPasswordScreen()),
      ),
      GoRoute(
        path: emailVerification,
        pageBuilder: (context, state) {
          final email = state.uri.queryParameters['email'] ?? '';
          return _fadeSlide(state, EmailVerificationScreen(email: email));
        },
      ),
      GoRoute(
        path: home,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const HomeScreen()),
      ),
      GoRoute(
        path: chat,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const ChatScreen()),
      ),
      GoRoute(
        path: voiceChat,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const VoiceChatScreen()),
      ),
      GoRoute(
        path: profile,
        pageBuilder: (context, state) =>
            _fadeSlide(state, const ProfileScreen()),
      ),
    ],
  );
}
