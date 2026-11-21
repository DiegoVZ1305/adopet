import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: pulso el icono {Icons.visibility_outlined}
Future<void> pulsoElIcono(WidgetTester tester, IconData icono) async {
  final destino = find.byIcon(icono);
  expect(destino, findsOneWidget);
  await tester.ensureVisible(destino);
  await tester.tap(destino);
  await tester.pumpAndSettle();
}
