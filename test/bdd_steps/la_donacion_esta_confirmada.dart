import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la donación está confirmada
Future<void> laDonacionEstaConfirmada(WidgetTester tester) async {
  expect(Mundo.donacion.isConfirmed, isTrue);
}
