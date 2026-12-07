/// Llaves del proyecto de Supabase.
///
/// Cópialas de Supabase › Project Settings › API (o "Connect"):
///   - Project URL           -> supabaseUrl
///   - anon / publishable key -> supabaseAnonKey
///
/// La anon key es pública (va dentro de la app); la seguridad real la dan
/// las políticas RLS de supabase/schema.sql. NUNCA pongas aquí la
/// service_role key.
///
/// También puedes pasarlas al compilar:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
class Config {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lnbysggzlxcrnadeetjd.supabase.co',
  );

  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxuYnlzZ2d6bHhjcm5hZGVldGpkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU3MjUyNzAsImV4cCI6MjExMTMwMTI3MH0.p2vX3Q3QmRcB5BffQX_ByOi63ZnqUVGdfNn0OQDoe68',
  );

  /// Bucket privado donde se guardan los archivos de los apuntes.
  static const bucketApuntes = 'apuntes';

  static bool get configurado => !supabaseAnonKey.contains('TU-');
}
