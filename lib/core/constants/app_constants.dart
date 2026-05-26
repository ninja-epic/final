class AppConstants {
  AppConstants._();

  static const String appName = 'GeminiChat AI';
  static const String appTagline = 'Your intelligent conversation partner';

  // Gemini Model
  static const String geminiModel = 'gemini-2.5-flash';

  // Supabase Tables
  static const String profilesTable = 'profiles';
  static const String chatSessionsTable = 'chat_sessions';
  static const String messagesTable = 'messages';

  // Session Types
  static const String sessionTypeText = 'text';
  static const String sessionTypeVoice = 'voice';

  // Message Roles
  static const String roleUser = 'user';
  static const String roleModel = 'model';

  // Secure Storage Keys
  static const String rememberMeKey = 'remember_me';
  static const String savedEmailKey = 'saved_email';
  static const String savedPasswordKey = 'saved_password';

  // Validation
  static const int minPasswordLength = 8;
  static const int maxMessageLength = 10000;

  // UI
  static const double borderRadius = 16.0;
  static const double cardBorderRadius = 20.0;
  static const Duration animationDuration = Duration(milliseconds: 300);
}
