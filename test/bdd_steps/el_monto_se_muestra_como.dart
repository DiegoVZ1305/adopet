import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el monto se muestra como {'Bs. 150.00'}
Future<void> elMontoSeMuestraComo(WidgetTester tester, String texto) async {
  expect(Mundo.donacion.formattedAmount, texto);
}
