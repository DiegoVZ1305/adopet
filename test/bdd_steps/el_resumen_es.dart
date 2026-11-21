import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el resumen es {'...'}
Future<void> elResumenEs(WidgetTester tester, String texto) async {
  expect(Mundo.resultado.summary, texto);
}
