// lib/config/app_config.dart
// Environment configuration loaded at build/run time via:
//   flutter run --dart-define-from-file=.env.json
//   flutter build apk --dart-define-from-file=.env.json
//
// Copy .env.example.json -> .env.json and fill in your values.
// Never put SUPABASE_SERVICE_KEY, SUPABASE_JWT_SECRET, HF_TOKEN,
// QURAN_CLIENT_SECRET, or SUNNAH_API_KEY in this file or .env.json.

class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://jjnbusmjsgjyjgomhuij.supabase.co',
  );

  /// Public anon/publishable key (safe in client ONLY when RLS is enabled).
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// FastAPI backend base URL (Hugging Face Spaces).
  static const String backendUrl = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'https://frnklnwrld-Me.hf.space',
  );

  /// Free static host URL where feedback-web/index.html is deployed.
  static const String feedbackWebUrl = String.fromEnvironment(
    'FEEDBACK_WEB_URL',
    defaultValue: 'https://kodessy.com/pool',
  );

  /// Optional: Google OAuth Web Client ID for native Google Sign-In -> Supabase.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
