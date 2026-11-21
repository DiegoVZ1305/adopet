// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['bdd'])
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bdd_hooks/hooks.dart';
import './../bdd_steps/un_perfil_con_el_rol.dart';
import './../bdd_steps/que_el_perfil_gestione_mascotas_es.dart';
import './../bdd_steps/que_el_perfil_sea_administracion_es.dart';
import './../bdd_steps/que_el_perfil_sea_refugio_es.dart';
import './../bdd_steps/que_el_perfil_sea_adoptante_es.dart';
import './../bdd_steps/un_perfil_sin_rol_declarado.dart';
import './../bdd_steps/se_le_cambia_el_rol_a.dart';
import './../bdd_steps/el_perfil_conserva_su_identificador.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Permisos por rol''', () {
    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets(
        '''Cada rol tiene los permisos de su rango ('adoptante', false, false, false, true)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Cada rol tiene los permisos de su rango ('adoptante', false, false, false, true)''');
        await unPerfilConElRol(tester, 'adoptante');
        await queElPerfilGestioneMascotasEs(tester, false);
        await queElPerfilSeaAdministracionEs(tester, false);
        await queElPerfilSeaRefugioEs(tester, false);
        await queElPerfilSeaAdoptanteEs(tester, true);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Cada rol tiene los permisos de su rango ('adoptante', false, false, false, true)''',
          success,
        );
      }
    });
    testWidgets(
        '''Cada rol tiene los permisos de su rango ('refugio', true, false, true, false)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Cada rol tiene los permisos de su rango ('refugio', true, false, true, false)''');
        await unPerfilConElRol(tester, 'refugio');
        await queElPerfilGestioneMascotasEs(tester, true);
        await queElPerfilSeaAdministracionEs(tester, false);
        await queElPerfilSeaRefugioEs(tester, true);
        await queElPerfilSeaAdoptanteEs(tester, false);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Cada rol tiene los permisos de su rango ('refugio', true, false, true, false)''',
          success,
        );
      }
    });
    testWidgets(
        '''Cada rol tiene los permisos de su rango ('admin', true, true, false, false)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Cada rol tiene los permisos de su rango ('admin', true, true, false, false)''');
        await unPerfilConElRol(tester, 'admin');
        await queElPerfilGestioneMascotasEs(tester, true);
        await queElPerfilSeaAdministracionEs(tester, true);
        await queElPerfilSeaRefugioEs(tester, false);
        await queElPerfilSeaAdoptanteEs(tester, false);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Cada rol tiene los permisos de su rango ('admin', true, true, false, false)''',
          success,
        );
      }
    });
    testWidgets(
        '''Un rol que llega vacío desde la base se trata como adoptante''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Un rol que llega vacío desde la base se trata como adoptante''');
        await unPerfilSinRolDeclarado(tester);
        await queElPerfilSeaAdoptanteEs(tester, true);
        await queElPerfilGestioneMascotasEs(tester, false);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Un rol que llega vacío desde la base se trata como adoptante''',
          success,
        );
      }
    });
    testWidgets('''Ascender a refugio no toca el resto del perfil''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Ascender a refugio no toca el resto del perfil''');
        await unPerfilConElRol(tester, 'adoptante');
        await seLeCambiaElRolA(tester, 'refugio');
        await queElPerfilGestioneMascotasEs(tester, true);
        await elPerfilConservaSuIdentificador(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Ascender a refugio no toca el resto del perfil''',
          success,
        );
      }
    });
  });
}
