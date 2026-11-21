import 'package:adoptapet/data/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: un perfil sin rol declarado
///
/// Se construye con `fromJson` a propósito: el respaldo a «adoptante» vive en
/// la deserialización, así que pasarle el rol por el constructor no probaría
/// nada. Es el caso de una fila escrita antes de que existiera la columna.
Future<void> unPerfilSinRolDeclarado(WidgetTester tester) async {
  Mundo.perfil = UserProfile.fromJson(const {
    'id': 'perfil-1',
    'full_name': 'Pablo Vargas',
    'created_at': '2026-11-21T12:00:00Z',
  });
}
