import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la donación está declarada
Future<void> laDonacionEstaDeclarada(WidgetTester tester) async {
  expect(Mundo.donacion.isDeclared, isTrue);
}
