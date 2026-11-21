import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el filtro no acota la edad
Future<void> elFiltroNoAcotaLaEdad(WidgetTester tester) async {
  expect(Mundo.filtro.ageMonthsRange, (null, null));
}
