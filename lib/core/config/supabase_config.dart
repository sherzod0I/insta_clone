/// Supabase credentials for the Instagram Clone app.
///
/// Replace [url] and [anonKey] with values from your Supabase project:
/// Dashboard → Project Settings → API
///
/// Or pass at build time:
/// ```
/// flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=eyJ...
/// ```
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: _defaultUrl,
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: _defaultAnonKey,
  );

  /// Paste your project URL here (or use --dart-define).
  static const String _defaultUrl = 'YOUR_SUPABASE_URL';

  /// Paste your anon/public key here (or use --dart-define).
  static const String _defaultAnonKey = 'YOUR_SUPABASE_ANON_KEY';

  static bool get isConfigured =>
      url != 'YOUR_SUPABASE_URL' &&
      anonKey != 'YOUR_SUPABASE_ANON_KEY' &&
      url.isNotEmpty &&
      anonKey.isNotEmpty &&
      url.startsWith('http');
}
