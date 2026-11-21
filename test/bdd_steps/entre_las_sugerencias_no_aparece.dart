import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: entre las sugerencias no aparece {'Simba'}
Future<void> entreLasSugerenciasNoAparece(
  WidgetTester tester,
  String nombre,
) async {
  final nombres = Mundo.resultado.recommendations
      .map((r) => r.pet.name)
      .toList();
  expect(nombres, isNot(contains(nombre)));
}
