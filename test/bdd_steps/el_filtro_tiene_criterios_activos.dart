import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el filtro tiene {0} criterios activos
Future<void> elFiltroTieneCriteriosActivos(
  WidgetTester tester,
  num esperados,
) async {
  expect(Mundo.filtro.activeCount, esperados);
}
