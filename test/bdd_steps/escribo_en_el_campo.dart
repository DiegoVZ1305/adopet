import 'package:flutter_test/flutter_test.dart';

import '_pantallas.dart';

/// Usage: escribo {'pablo@ejemplo.com'} en el campo {'Correo electrónico'}
Future<void> escriboEnElCampo(
  WidgetTester tester,
  String texto,
  String etiqueta,
) async {
  await tester.enterText(entradaDelCampo(etiqueta), texto);
  await tester.pump();
}
