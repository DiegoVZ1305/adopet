import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la solicitud está aprobada
Future<void> laSolicitudEstaAprobada(WidgetTester tester) async {
  expect(Mundo.solicitud.isApproved, isTrue);
}
