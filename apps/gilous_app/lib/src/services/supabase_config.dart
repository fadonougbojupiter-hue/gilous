/// Configuration Supabase injectée au build via `--dart-define` :
///   --dart-define=SUPABASE_URL=https://...supabase.co
///   --dart-define=SUPABASE_ANON_KEY=sb_publishable_...
/// Seule la clé publique est utilisée côté client ; jamais la clé
/// `service_role`/`secret`. Sans configuration, l'app reste 100 %
/// fonctionnelle en mode invité (écrans Compte : « service indisponible »).
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
