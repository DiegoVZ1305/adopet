import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el filtro acota la edad entre `<desde>` y `<hasta>` meses
Future<void> elFiltroAcotaLaEdadEntreYMeses(
  WidgetTester tester,
  int? desde,
  int? hasta,
) async {
  expect(Mundo.filtro.ageMonthsRange, (desde, hasta));
}
