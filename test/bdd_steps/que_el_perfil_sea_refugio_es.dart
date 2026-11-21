import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: que el perfil sea refugio es {true}
Future<void> queElPerfilSeaRefugioEs(WidgetTester tester, bool esperado) async {
  expect(Mundo.perfil.isShelter, esperado);
}
