import 'package:adoptapet/core/theme/app_theme.dart';
import 'package:adoptapet/presentation/screens/auth/login_screen.dart';
import 'package:adoptapet/presentation/screens/auth/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tamanos representativos de los tres dispositivos que tiene que soportar
/// la pantalla de login.
const _sizes = <String, Size>{
  'telefono pequeno': Size(320, 568),
  'telefono':         Size(390, 844),
  'telefono apaisado':Size(844, 390),
  'tablet':           Size(834, 1112),
  'escritorio':       Size(1440, 900),
  // La web arranca y se redimensiona pasando por ventanas de 1 px: el
  // layout no puede desbordar ahi.
  'ventana minima':   Size(1, 1),
};

Future<void> _pumpScreen(WidgetTester tester, Size size, Widget screen) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpLogin(WidgetTester tester, Size size) =>
    _pumpScreen(tester, size, const LoginScreen());

Future<void> _pumpRegister(WidgetTester tester, Size size) =>
    _pumpScreen(tester, size, const RegisterScreen());

void main() {
  group('LoginScreen', () {
    testWidgets('ya no ofrece recuperar la contrasena', (tester) async {
      await _pumpLogin(tester, const Size(390, 844));

      expect(find.textContaining('Olvidaste'), findsNothing);
      expect(find.textContaining('contraseña', findRichText: true),
          findsWidgets); // el campo sigue ahi
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });

    testWidgets('el boton principal ocupa el ancho del formulario',
        (tester) async {
      await _pumpLogin(tester, const Size(390, 844));

      final button = tester.getSize(find.widgetWithText(ElevatedButton, 'Iniciar sesión'));
      // 390 de ancho menos 20 px de margen a cada lado.
      expect(button.width, 350);
      // Objetivo tactil comodo en movil.
      expect(button.height, greaterThanOrEqualTo(48));
    });

    for (final entry in _sizes.entries) {
      testWidgets('cabe sin desbordes en ${entry.key}', (tester) async {
        await _pumpLogin(tester, entry.value);

        expect(tester.takeException(), isNull);
        expect(find.text('Iniciar sesión'), findsOneWidget);

        if (entry.value.width < 100) return; // no hay nada que medir

        // Ningun elemento se sale por los lados.
        final button =
            tester.getRect(find.widgetWithText(ElevatedButton, 'Iniciar sesión'));
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(entry.value.width));
      });
    }

    testWidgets('en escritorio muestra el panel de marca', (tester) async {
      await _pumpLogin(tester, const Size(1440, 900));
      expect(find.text('AdoPet'), findsOneWidget);
    });

    testWidgets('en telefono no hay panel de marca', (tester) async {
      await _pumpLogin(tester, const Size(390, 844));
      // El panel lateral solo existe en escritorio.
      expect(find.text('AdoPet'), findsNothing);
    });
  });

  group('RegisterScreen', () {
    for (final entry in _sizes.entries) {
      testWidgets('cabe sin desbordes en ${entry.key}', (tester) async {
        await _pumpRegister(tester, entry.value);

        expect(tester.takeException(), isNull);
        if (entry.value.width < 100) return; // no hay nada que medir

        final button =
            tester.getRect(find.widgetWithText(ElevatedButton, 'Crear cuenta'));
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(entry.value.width));
      });
    }
  });

  group('modo oscuro', () {
    for (final pantalla in {'login': const LoginScreen(),
                            'registro': const RegisterScreen()}.entries) {
      testWidgets('${pantalla.key} se pinta en oscuro sin desbordes',
          (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(theme: AppTheme.dark, home: pantalla.value),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
