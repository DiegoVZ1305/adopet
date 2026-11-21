import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: no hay sugerencias
Future<void> noHaySugerencias(WidgetTester tester) async {
  expect(Mundo.resultado.recommendations, isEmpty);
}
