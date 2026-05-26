import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/profile_model.dart';
import '../../../core/services/auth_service.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
  emailVerificationSent,
  passwordResetSent,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AuthStatus _status = AuthStatus.initial;
  ProfileModel? _profile;
  String? _errorMessage;
  StreamSubscription<AuthState>? _authSubscription;

  // Remember Me state
  bool _rememberMe = false;
  String? _savedEmail;
  String? _savedPassword;

  AuthProvider() {
    _init();
  }

  // ─── Getters ───────────────────────────────────────────────

  AuthStatus get status => _status;
  ProfileModel? get profile => _profile;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;
  bool get rememberMe => _rememberMe;
  String? get savedEmail => _savedEmail;
  String? get savedPassword => _savedPassword;
  User? get currentUser => _authService.currentUser;

  // ─── Initialization ────────────────────────────────────────

  Future<void> _init() async {
    // Load saved credentials
    await _loadSavedCredentials();

    // Listen for auth state changes
    _authSubscription = _authService.onAuthStateChange.listen(
      (authState) async {
        final event = authState.event;
        final session = authState.session;

        switch (event) {
          case AuthChangeEvent.signedIn:
          case AuthChangeEvent.tokenRefreshed:
            if (session != null) {
              await _loadProfile();
              _status = AuthStatus.authenticated;
            }
            break;
          case AuthChangeEvent.signedOut:
            _profile = null;
            _status = AuthStatus.unauthenticated;
            break;
          case AuthChangeEvent.passwordRecovery:
            // User clicked the password reset link
            break;
          default:
            break;
        }
        notifyListeners();
      },
    );

    // Check if already signed in
    if (_authService.isAuthenticated) {
      await _loadProfile();
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> _loadSavedCredentials() async {
    final creds = await _authService.getSavedCredentials();
    _rememberMe = creds['rememberMe'] == 'true';
    _savedEmail = creds['email'];
    _savedPassword = creds['password'];
  }

  Future<void> _loadProfile() async {
    try {
      _profile = await _authService.getProfile();
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  // ─── Sign Up ───────────────────────────────────────────────

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      _status = AuthStatus.loading;
      _errorMessage = null;
      notifyListeners();

      final response = await _authService.signUp(
        email: email,
        password: password,
        fullName: fullName,
      );

      // If email confirmation is required, user won't be logged in yet
      if (response.user != null &&
          response.user!.emailConfirmedAt == null) {
        _status = AuthStatus.emailVerificationSent;
        notifyListeners();
        return true;
      }

      // If auto-confirm is enabled (dev mode), user is logged in immediately
      if (response.session != null) {
        await _loadProfile();
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }

      _status = AuthStatus.emailVerificationSent;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  // ─── Sign In ───────────────────────────────────────────────

  Future<bool> signIn({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      _status = AuthStatus.loading;
      _errorMessage = null;
      notifyListeners();

      await _authService.signIn(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );

      _rememberMe = rememberMe;
      if (rememberMe) {
        _savedEmail = email;
        _savedPassword = password;
      } else {
        _savedEmail = null;
        _savedPassword = null;
      }

      await _loadProfile();
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  // ─── Password Reset ────────────────────────────────────────

  Future<bool> resetPassword({required String email}) async {
    try {
      _status = AuthStatus.loading;
      _errorMessage = null;
      notifyListeners();

      await _authService.resetPassword(email: email);

      _status = AuthStatus.passwordResetSent;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred.';
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  // ─── Resend Verification ───────────────────────────────────

  Future<void> resendVerification({required String email}) async {
    try {
      await _authService.resendVerificationEmail(email: email);
    } catch (e) {
      _errorMessage = 'Could not resend verification email.';
      notifyListeners();
    }
  }

  // ─── Sign Out ──────────────────────────────────────────────

  Future<void> signOut() async {
    await _authService.signOut();
    _profile = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ─── Update Profile ────────────────────────────────────────

  Future<bool> updateProfile({String? fullName, String? avatarUrl}) async {
    try {
      _profile = await _authService.updateProfile(
        fullName: fullName,
        avatarUrl: avatarUrl,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not update profile.';
      notifyListeners();
      return false;
    }
  }

  // ─── Clear Error ───────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    if (_status == AuthStatus.error) {
      _status = _authService.isAuthenticated
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
