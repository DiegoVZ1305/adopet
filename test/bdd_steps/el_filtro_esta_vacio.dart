import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el filtro está vacío
Future<void> elFiltroEstaVacio(WidgetTester tester) async {
  expect(Mundo.filtro.isEmpty, isTrue);
}
