import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '_pantallas.dart';

/// Usage: veo el campo {'Correo electrónico'}
Future<void> veoElCampo(WidgetTester tester, String etiqueta) async {
  expect(campoConEtiqueta(etiqueta), findsOneWidget);
  expect(entradaDelCampo(etiqueta), findsOneWidget);
  expect(tester.widget<TextField>(entradaDelCampo(etiqueta)).enabled, isTrue);
}
