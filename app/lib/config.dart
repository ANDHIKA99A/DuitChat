/// Pengaturan yang dibaca saat build dari file env.json:
///   flutter run --dart-define-from-file=env.json
///
/// env.json tidak di-commit. Contohnya ada di env.example.json.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isLengkap => supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
