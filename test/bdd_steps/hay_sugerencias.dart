import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: hay {1} sugerencias
Future<void> haySugerencias(WidgetTester tester, num cuantas) async {
  expect(Mundo.resultado.recommendations, hasLength(cuantas));
}
