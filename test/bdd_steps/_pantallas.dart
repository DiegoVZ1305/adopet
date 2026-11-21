import 'package:adoptapet/core/theme/app_theme.dart';
import 'package:adoptapet/presentation/screens/auth/auth_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tamaño de referencia de los escenarios: un teléfono normal. Las pantallas
/// de autenticación cambian de layout en escritorio, y las features describen
/// el comportamiento del formulario, no el del panel de marca.
const Size tamanoTelefono = Size(390, 844);

/// Monta una pantalla suelta, sin router ni Supabase.
///
/// Las pantallas de autenticación validan en el cliente antes de llamar al
/// backend, así que los escenarios de validación no necesitan sesión ni red.
Future<void> abrirPantalla(WidgetTester tester, Widget pantalla) async {
  tester.view.physicalSize = tamanoTelefono;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(theme: AppTheme.light, home: pantalla),
    ),
  );
  await tester.pumpAndSettle();
}

/// El [AuthField] cuya etiqueta es [etiqueta].
///
/// `AuthField` pinta la etiqueta en un `Text` encima del `TextField`, así que
/// el campo se localiza subiendo desde ese texto en lugar de por posición.
/// Buscar por índice haría que añadir un campo rompiera escenarios ajenos.
Finder campoConEtiqueta(String etiqueta) =>
    find.ancestor(of: find.text(etiqueta), matching: find.byType(AuthField));

/// El `TextField` que hay dentro del campo etiquetado [etiqueta].
Finder entradaDelCampo(String etiqueta) => find.descendant(
  of: campoConEtiqueta(etiqueta),
  matching: find.byType(TextField),
);
