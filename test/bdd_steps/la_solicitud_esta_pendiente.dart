import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la solicitud está pendiente
Future<void> laSolicitudEstaPendiente(WidgetTester tester) async {
  expect(Mundo.solicitud.isPending, isTrue);
}
