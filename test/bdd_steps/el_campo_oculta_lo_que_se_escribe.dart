import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '_pantallas.dart';

/// Usage: el campo {'Contraseña'} oculta lo que se escribe
Future<void> elCampoOcultaLoQueSeEscribe(
  WidgetTester tester,
  String etiqueta,
) async {
  expect(
    tester.widget<TextField>(entradaDelCampo(etiqueta)).obscureText,
    isTrue,
  );
}
