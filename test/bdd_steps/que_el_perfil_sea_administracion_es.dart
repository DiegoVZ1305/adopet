import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: que el perfil sea administración es {true}
Future<void> queElPerfilSeaAdministracionEs(
  WidgetTester tester,
  bool esperado,
) async {
  expect(Mundo.perfil.isAdmin, esperado);
}
