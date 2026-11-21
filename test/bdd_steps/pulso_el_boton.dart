import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: pulso el botón {'Iniciar sesión'}
Future<void> pulsoElBoton(WidgetTester tester, String etiqueta) async {
  final boton = find.widgetWithText(ElevatedButton, etiqueta);
  expect(
    boton,
    findsOneWidget,
    reason: 'No hay ningún botón rotulado «$etiqueta» en la pantalla.',
  );
  await tester.ensureVisible(boton);
  await tester.tap(boton);
  // El aviso de error entra con un desvanecido de 220 ms.
  await tester.pumpAndSettle();
}
