import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el filtro no tiene especie
Future<void> elFiltroNoTieneEspecie(WidgetTester tester) async {
  expect(Mundo.filtro.species, isNull);
}
