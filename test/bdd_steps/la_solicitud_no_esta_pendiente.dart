import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la solicitud no está pendiente
Future<void> laSolicitudNoEstaPendiente(WidgetTester tester) async {
  expect(Mundo.solicitud.isPending, isFalse);
}
