import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la primera sugerencia es {'Luna'}
Future<void> laPrimeraSugerenciaEs(WidgetTester tester, String nombre) async {
  expect(Mundo.resultado.recommendations, isNotEmpty);
  expect(Mundo.resultado.recommendations.first.pet.name, nombre);
}
