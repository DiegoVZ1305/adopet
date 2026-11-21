import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la solicitud recuerda la mascota {'Luna'}
///
/// El nombre llega en el mismo `select` que la solicitud, para que la lista
/// de «Mis solicitudes» no tenga que consultar cada mascota aparte.
Future<void> laSolicitudRecuerdaLaMascota(
  WidgetTester tester,
  String nombre,
) async {
  expect(Mundo.solicitud.petName, nombre);
}
