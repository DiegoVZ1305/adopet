import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '_pantallas.dart';

/// Usage: el campo {'Contraseña'} muestra lo que se escribe
Future<void> elCampoMuestraLoQueSeEscribe(
  WidgetTester tester,
  String etiqueta,
) async {
  expect(
    tester.widget<TextField>(entradaDelCampo(etiqueta)).obscureText,
    isFalse,
  );
}
