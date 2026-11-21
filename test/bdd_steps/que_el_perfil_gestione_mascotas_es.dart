import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: que el perfil gestione mascotas es {true}
Future<void> queElPerfilGestioneMascotasEs(
  WidgetTester tester,
  bool esperado,
) async {
  expect(Mundo.perfil.canManagePets, esperado);
}
