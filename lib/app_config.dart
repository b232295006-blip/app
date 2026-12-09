/// Supabase тохиргоо (багийн backend). Хэрэв солих бол:
/// flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://gxoyvzexulnevvqkoypd.supabase.co',
);
const String kSupabaseKey = String.fromEnvironment(
  'SUPABASE_KEY',
  defaultValue: 'sb_publishable_Lvs2YytKvD65JFmhB0oTSw_At9hyZNl',
);
