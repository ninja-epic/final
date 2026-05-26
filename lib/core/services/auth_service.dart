import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_constants.dart';
import '../models/profile_model.dart';

/// Service class for all authentication operations using Supabase GoTrue.
class AuthService {
  final SupabaseClient _client = Supabase.instance.client;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // ─── Current User Helpers ──────────────────────────────────

  /// Returns the currently authenticated Supabase user, or null.
  User? get currentUser => _client.auth.currentUser;

  /// Returns the user ID of the current session, or null.
  String? get currentUserId => currentUser?.id;

  /// Whether a user is currently signed in.
  bool get isAuthenticated => currentUser != null;

  /// Stream of auth state changes (sign-in, sign-out, token refresh, etc.)
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  // ─── Registration ──────────────────────────────────────────

  /// Register a new user with email, password, and full name.
  ///
  /// The profile row is created automatically by the Supabase trigger
  /// `on_auth_user_created`, which reads `full_name` from `raw_user_meta_data`.
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
    return response;
  }

  // ─── Login ─────────────────────────────────────────────────

  /// Sign in with email and password.
  ///
  /// If [rememberMe] is true, credentials are stored in secure storage
  /// so the login screen can pre-fill them next time.
  Future<AuthResponse> signIn({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    // Persist or clear "Remember Me" credentials
    if (rememberMe) {
      await _secureStorage.write(
        key: AppConstants.rememberMeKey,
        value: 'true',
      );
      await _secureStorage.write(
        key: AppConstants.savedEmailKey,
        value: email.trim(),
      );
      await _secureStorage.write(
        key: AppConstants.savedPasswordKey,
        value: password,
      );
    } else {
      await clearSavedCredentials();
    }

    return response;
  }

  // ─── Password Reset ────────────────────────────────────────

  /// Send a password reset email.
  Future<void> resetPassword({required String email}) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  /// Update the password for the currently signed-in user.
  /// Used after clicking the reset link and being redirected back.
  Future<UserResponse> updatePassword({required String newPassword}) async {
    final response = await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
    return response;
  }

  // ─── Sign Out ──────────────────────────────────────────────

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // ─── Profile Operations ────────────────────────────────────

  /// Fetch the profile for the current user.
  Future<ProfileModel?> getProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;

    final data = await _client
        .from(AppConstants.profilesTable)
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) return null;
    return ProfileModel.fromJson(data);
  }

  /// Update the profile for the current user.
  Future<ProfileModel> updateProfile({
    String? fullName,
    String? avatarUrl,
  }) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    final updates = <String, dynamic>{};
    if (fullName != null) updates['full_name'] = fullName.trim();
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

    final data = await _client
        .from(AppConstants.profilesTable)
        .update(updates)
        .eq('id', userId)
        .select()
        .single();

    return ProfileModel.fromJson(data);
  }

  // ─── Remember Me ───────────────────────────────────────────

  /// Read saved credentials from secure storage.
  Future<Map<String, String?>> getSavedCredentials() async {
    final rememberMe = await _secureStorage.read(
      key: AppConstants.rememberMeKey,
    );
    if (rememberMe != 'true') {
      return {'email': null, 'password': null, 'rememberMe': 'false'};
    }

    final email = await _secureStorage.read(key: AppConstants.savedEmailKey);
    final password = await _secureStorage.read(
      key: AppConstants.savedPasswordKey,
    );

    return {
      'email': email,
      'password': password,
      'rememberMe': 'true',
    };
  }

  /// Clear all saved credentials.
  Future<void> clearSavedCredentials() async {
    await _secureStorage.delete(key: AppConstants.rememberMeKey);
    await _secureStorage.delete(key: AppConstants.savedEmailKey);
    await _secureStorage.delete(key: AppConstants.savedPasswordKey);
  }

  // ─── Email Verification ────────────────────────────────────

  /// Resend the confirmation/verification email.
  Future<void> resendVerificationEmail({required String email}) async {
    await _client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }
}
