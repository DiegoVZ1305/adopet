// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['bdd'])
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bdd_hooks/hooks.dart';
import './../bdd_steps/que_abro_la_pantalla_de_inicio_de_sesion.dart';
import './../bdd_steps/veo_el_texto.dart';
import './../bdd_steps/veo_el_campo.dart';
import './../bdd_steps/veo_el_boton.dart';
import './../bdd_steps/no_veo_ningun_texto_que_contenga.dart';
import './../bdd_steps/pulso_el_boton.dart';
import './../bdd_steps/escribo_en_el_campo.dart';
import './../bdd_steps/el_campo_oculta_lo_que_se_escribe.dart';
import './../bdd_steps/pulso_el_icono.dart';
import './../bdd_steps/el_campo_muestra_lo_que_se_escribe.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Inicio de sesión''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await queAbroLaPantallaDeInicioDeSesion(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''El formulario pide correo y contraseña''', (tester) async {
      var success = true;
      try {
        await beforeEach('''El formulario pide correo y contraseña''');
        await bddSetUp(tester);
        await veoElTexto(tester, 'Bienvenido de nuevo');
        await veoElCampo(tester, 'Correo electrónico');
        await veoElCampo(tester, 'Contraseña');
        await veoElBoton(tester, 'Iniciar sesión');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''El formulario pide correo y contraseña''',
          success,
        );
      }
    });
    testWidgets('''No se ofrece recuperar la contraseña''', (tester) async {
      var success = true;
      try {
        await beforeEach('''No se ofrece recuperar la contraseña''');
        await bddSetUp(tester);
        await noVeoNingunTextoQueContenga(tester, 'Olvidaste');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''No se ofrece recuperar la contraseña''',
          success,
        );
      }
    });
    testWidgets('''Un formulario vacío reclama el correo''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Un formulario vacío reclama el correo''');
        await bddSetUp(tester);
        await pulsoElBoton(tester, 'Iniciar sesión');
        await veoElTexto(tester, 'Ingrese su correo');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Un formulario vacío reclama el correo''',
          success,
        );
      }
    });
    testWidgets('''Un correo sin arroba no sale de la pantalla''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Un correo sin arroba no sale de la pantalla''');
        await bddSetUp(tester);
        await escriboEnElCampo(tester, 'pablo', 'Correo electrónico');
        await escriboEnElCampo(tester, 'secreta123', 'Contraseña');
        await pulsoElBoton(tester, 'Iniciar sesión');
        await veoElTexto(tester, 'Correo electrónico no válido');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Un correo sin arroba no sale de la pantalla''',
          success,
        );
      }
    });
    testWidgets(
        '''Una contraseña de menos de seis caracteres no sale de la pantalla''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Una contraseña de menos de seis caracteres no sale de la pantalla''');
        await bddSetUp(tester);
        await escriboEnElCampo(
            tester, 'pablo@ejemplo.com', 'Correo electrónico');
        await escriboEnElCampo(tester, '123', 'Contraseña');
        await pulsoElBoton(tester, 'Iniciar sesión');
        await veoElTexto(tester, 'Debe tener al menos 6 caracteres');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Una contraseña de menos de seis caracteres no sale de la pantalla''',
          success,
        );
      }
    });
    testWidgets('''La contraseña se escribe oculta y se puede revelar''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''La contraseña se escribe oculta y se puede revelar''');
        await bddSetUp(tester);
        await elCampoOcultaLoQueSeEscribe(tester, 'Contraseña');
        await pulsoElIcono(tester, Icons.visibility_outlined);
        await elCampoMuestraLoQueSeEscribe(tester, 'Contraseña');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''La contraseña se escribe oculta y se puede revelar''',
          success,
        );
      }
    });
  });
}
