/// Build-time configuration, injected with `--dart-define`.
///
/// Only public values belong here (the Supabase URL and the publishable key
/// are designed to ship inside client apps). Secrets such as `service_role`
/// must never be passed to the app.
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  /// The Movie Database key (API key or read access token): translated
  /// synopses. Empty disables the lookup.
  static const String tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');
  static const String appVersion =
      String.fromEnvironment('APP_VERSION', defaultValue: '2.0.0');

  /// True when the build was configured with a Supabase project.
  static bool get hasBackend =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
