import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el filtro tiene el sexo {'female'}
Future<void> elFiltroTieneElSexo(WidgetTester tester, String sexo) async {
  expect(Mundo.filtro.gender, sexo);
}
