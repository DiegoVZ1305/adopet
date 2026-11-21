import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la solicitud se muestra como {'Pendiente'}
Future<void> laSolicitudSeMuestraComo(
  WidgetTester tester,
  String etiqueta,
) async {
  expect(Mundo.solicitud.statusLabel, etiqueta);
}
