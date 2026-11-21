// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['bdd'])
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bdd_hooks/hooks.dart';
import './../bdd_steps/que_abro_la_pantalla_de_registro.dart';
import './../bdd_steps/veo_el_campo.dart';
import './../bdd_steps/veo_el_boton.dart';
import './../bdd_steps/escribo_en_el_campo.dart';
import './../bdd_steps/pulso_el_boton.dart';
import './../bdd_steps/veo_el_texto.dart';
import './../bdd_steps/no_veo_el_texto.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Registro de cuenta''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await queAbroLaPantallaDeRegistro(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''El formulario pide los cuatro datos''', (tester) async {
      var success = true;
      try {
        await beforeEach('''El formulario pide los cuatro datos''');
        await bddSetUp(tester);
        await veoElCampo(tester, 'Nombre completo');
        await veoElCampo(tester, 'Correo electrónico');
        await veoElCampo(tester, 'Contraseña');
        await veoElCampo(tester, 'Confirmar contraseña');
        await veoElBoton(tester, 'Crear cuenta');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''El formulario pide los cuatro datos''',
          success,
        );
      }
    });
    testWidgets('''Un nombre de menos de tres letras no sale de la pantalla''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Un nombre de menos de tres letras no sale de la pantalla''');
        await bddSetUp(tester);
        await escriboEnElCampo(tester, 'Pa', 'Nombre completo');
        await escriboEnElCampo(
            tester, 'pablo@ejemplo.com', 'Correo electrónico');
        await escriboEnElCampo(tester, 'secreta123', 'Contraseña');
        await escriboEnElCampo(tester, 'secreta123', 'Confirmar contraseña');
        await pulsoElBoton(tester, 'Crear cuenta');
        await veoElTexto(tester, 'El nombre debe tener al menos 3 caracteres');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Un nombre de menos de tres letras no sale de la pantalla''',
          success,
        );
      }
    });
    testWidgets('''Dos contraseñas distintas no sale de la pantalla''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Dos contraseñas distintas no sale de la pantalla''');
        await bddSetUp(tester);
        await escriboEnElCampo(tester, 'Pablo Vargas', 'Nombre completo');
        await escriboEnElCampo(
            tester, 'pablo@ejemplo.com', 'Correo electrónico');
        await escriboEnElCampo(tester, 'secreta123', 'Contraseña');
        await escriboEnElCampo(tester, 'secreta124', 'Confirmar contraseña');
        await pulsoElBoton(tester, 'Crear cuenta');
        await veoElTexto(tester, 'Las contraseñas no coinciden');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Dos contraseñas distintas no sale de la pantalla''',
          success,
        );
      }
    });
    testWidgets('''Solo se muestra el primer error''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Solo se muestra el primer error''');
        await bddSetUp(tester);
        await pulsoElBoton(tester, 'Crear cuenta');
        await veoElTexto(tester, 'Ingrese su nombre');
        await noVeoElTexto(tester, 'Ingrese su correo');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Solo se muestra el primer error''',
          success,
        );
      }
    });
  });
}
