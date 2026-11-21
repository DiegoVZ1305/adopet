import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la donación no está confirmada
Future<void> laDonacionNoEstaConfirmada(WidgetTester tester) async {
  expect(Mundo.donacion.isConfirmed, isFalse);
}
