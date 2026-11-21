import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el perfil conserva su identificador
Future<void> elPerfilConservaSuIdentificador(WidgetTester tester) async {
  expect(Mundo.perfil.id, 'perfil-1');
  expect(Mundo.perfil.fullName, 'Pablo Vargas');
}
