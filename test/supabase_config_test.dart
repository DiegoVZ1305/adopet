import 'package:adoptapet/core/config/supabase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SupabaseConfig', () {
    test('la URL es solo el host del proyecto, sin rutas', () {
      final uri = Uri.parse(SupabaseConfig.url);

      // Con '/rest/v1/' pegado detras, el registro pedia
      // '.../rest/v1//auth/v1/signup' y respondia PostgREST con
      // 404 PGRST125 en lugar de Auth.
      expect(uri.path, anyOf(isEmpty, equals('/')),
          reason: 'El cliente añade /auth/v1 y /rest/v1 por su cuenta');
      expect(uri.scheme, 'https');
      expect(uri.host, isNotEmpty);
      expect(uri.hasQuery, isFalse);
    });

    test('la clave no es la secreta', () {
      // sb_secret_ se salta el RLS: en el cliente expondria toda la base.
      expect(SupabaseConfig.anonKey.startsWith('sb_secret_'), isFalse);
      expect(SupabaseConfig.anonKey, isNotEmpty);
    });

    test('validate() acepta la configuracion actual', () {
      expect(SupabaseConfig.validate, returnsNormally);
    });
  });
}
