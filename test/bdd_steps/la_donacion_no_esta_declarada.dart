import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la donación no está declarada
Future<void> laDonacionNoEstaDeclarada(WidgetTester tester) async {
  expect(Mundo.donacion.isDeclared, isFalse);
}
