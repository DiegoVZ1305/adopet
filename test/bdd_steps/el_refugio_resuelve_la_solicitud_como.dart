import 'package:flutter_test/flutter_test.dart';

import '_datos.dart';
import '_mundo.dart';

/// Usage: el refugio resuelve la solicitud como {'approved'}
Future<void> elRefugioResuelveLaSolicitudComo(
  WidgetTester tester,
  String estado,
) async {
  Mundo.solicitud = conEstadoSolicitud(Mundo.solicitud, estado);
}
