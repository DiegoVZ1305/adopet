import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: que el perfil sea adoptante es {true}
Future<void> queElPerfilSeaAdoptanteEs(
  WidgetTester tester,
  bool esperado,
) async {
  expect(Mundo.perfil.isAdoptante, esperado);
}
