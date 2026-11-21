import 'package:adoptapet/data/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '_datos.dart';
import '_mundo.dart';

/// Usage: un perfil con el rol {'adoptante'}
Future<void> unPerfilConElRol(WidgetTester tester, String rol) async {
  Mundo.perfil = UserProfile(
    id: 'perfil-1',
    fullName: 'Pablo Vargas',
    role: rol,
    createdAt: fechaDeReferencia,
  );
}
