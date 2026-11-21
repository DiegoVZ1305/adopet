import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la solicitud no está rechazada
Future<void> laSolicitudNoEstaRechazada(WidgetTester tester) async {
  expect(Mundo.solicitud.isRejected, isFalse);
}
