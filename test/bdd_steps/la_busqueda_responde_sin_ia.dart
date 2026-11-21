import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la búsqueda responde sin IA
Future<void> laBusquedaRespondeSinIa(WidgetTester tester) async {
  expect(Mundo.resultado.usedAi, isFalse);
}
