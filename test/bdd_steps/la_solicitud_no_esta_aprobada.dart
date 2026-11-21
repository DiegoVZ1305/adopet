import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la solicitud no está aprobada
Future<void> laSolicitudNoEstaAprobada(WidgetTester tester) async {
  expect(Mundo.solicitud.isApproved, isFalse);
}
