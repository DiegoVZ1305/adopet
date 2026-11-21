import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la donación ya no es igual a la que registré
///
/// `Donation` incluye el estado en `==`, así que la lista de donaciones de un
/// refugio se repinta cuando una pasa a confirmada. Comparando solo por `id`
/// la fila se quedaría con la etiqueta antigua.
Future<void> laDonacionYaNoEsIgualALaQueRegistre(WidgetTester tester) async {
  expect(Mundo.donacion, isNot(Mundo.donacionRegistrada));
  expect(Mundo.donacion.id, Mundo.donacionRegistrada.id);
}
