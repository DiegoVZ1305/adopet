import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el filtro no está vacío
Future<void> elFiltroNoEstaVacio(WidgetTester tester) async {
  expect(Mundo.filtro.isEmpty, isFalse);
}
