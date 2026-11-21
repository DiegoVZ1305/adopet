import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la donación se muestra como {'Por confirmar'}
Future<void> laDonacionSeMuestraComo(
  WidgetTester tester,
  String etiqueta,
) async {
  expect(Mundo.donacion.statusLabel, etiqueta);
}
