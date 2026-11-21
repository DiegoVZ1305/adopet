class SupabaseConfig {
  /// URL base del proyecto, sin rutas: el cliente añade /auth/v1 y /rest/v1.
  static const String url = 'https://qgvojcmlnxmgpdwymjql.supabase.co';

  /// Clave publicable: es pública por diseño, lo que protege los datos es el RLS.
  static const String anonKey =
      'sb_publishable_Ptoeweb4q118f8Tyx4S4jQ_y4DPfIbo';

  /// Falla al arrancar si la configuración tiene una forma que no funciona.
  static void validate() {
    assert(anonKey.isNotEmpty, 'SupabaseConfig.anonKey esta vacia.');
    assert(
      !anonKey.startsWith('sb_secret_'),
      'SupabaseConfig.anonKey es una clave secreta. Esa clave se salta el '
      'RLS y no puede ir en la app: usa la publicable (sb_publishable_...).',
    );

    final uri = Uri.tryParse(url);
    assert(
      uri != null && uri.hasScheme && uri.host.isNotEmpty,
      'SupabaseConfig.url no es una URL valida: "$url"',
    );

    // El assert anterior ya promueve uri a no nulo.
    final path = uri!.path;
    assert(
      path.isEmpty || path == '/',
      'SupabaseConfig.url debe ser solo el host del proyecto, sin rutas. '
      'Tiene "$path"; dejala como '
      '"${uri.replace(path: '').toString()}".',
    );
  }
}
