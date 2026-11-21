import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: veo el botón {'Iniciar sesión'}
Future<void> veoElBoton(WidgetTester tester, String etiqueta) async {
  expect(find.widgetWithText(ElevatedButton, etiqueta), findsOneWidget);
}
