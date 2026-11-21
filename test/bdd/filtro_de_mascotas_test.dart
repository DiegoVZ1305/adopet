// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['bdd'])
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bdd_hooks/hooks.dart';
import './../bdd_steps/un_filtro_de_mascotas_vacio.dart';
import './../bdd_steps/el_filtro_esta_vacio.dart';
import './../bdd_steps/el_filtro_tiene_criterios_activos.dart';
import './../bdd_steps/el_filtro_no_acota_la_edad.dart';
import './../bdd_steps/elijo_la_especie.dart';
import './../bdd_steps/elijo_el_sexo.dart';
import './../bdd_steps/elijo_el_tramo_de_edad.dart';
import './../bdd_steps/el_filtro_no_esta_vacio.dart';
import './../bdd_steps/quito_la_especie.dart';
import './../bdd_steps/el_filtro_no_tiene_especie.dart';
import './../bdd_steps/el_filtro_tiene_el_sexo.dart';
import './../bdd_steps/el_filtro_acota_la_edad_entre_y_meses.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Filtro de mascotas''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await unFiltroDeMascotasVacio(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Un filtro recién abierto no acota nada''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Un filtro recién abierto no acota nada''');
        await bddSetUp(tester);
        await elFiltroEstaVacio(tester);
        await elFiltroTieneCriteriosActivos(tester, 0);
        await elFiltroNoAcotaLaEdad(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Un filtro recién abierto no acota nada''',
          success,
        );
      }
    });
    testWidgets('''Cada criterio elegido suma al contador''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Cada criterio elegido suma al contador''');
        await bddSetUp(tester);
        await elijoLaEspecie(tester, 'dog');
        await elijoElSexo(tester, 'female');
        await elijoElTramoDeEdad(tester, 'joven');
        await elFiltroTieneCriteriosActivos(tester, 3);
        await elFiltroNoEstaVacio(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Cada criterio elegido suma al contador''',
          success,
        );
      }
    });
    testWidgets('''Quitar un criterio lo borra sin tocar los demás''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Quitar un criterio lo borra sin tocar los demás''');
        await bddSetUp(tester);
        await elijoLaEspecie(tester, 'dog');
        await elijoElSexo(tester, 'female');
        await quitoLaEspecie(tester);
        await elFiltroTieneCriteriosActivos(tester, 1);
        await elFiltroNoTieneEspecie(tester);
        await elFiltroTieneElSexo(tester, 'female');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Quitar un criterio lo borra sin tocar los demás''',
          success,
        );
      }
    });
    testWidgets('''El tramo de edad se traduce a meses ('cachorro', 0, 12)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''El tramo de edad se traduce a meses ('cachorro', 0, 12)''');
        await bddSetUp(tester);
        await elijoElTramoDeEdad(tester, 'cachorro');
        await elFiltroAcotaLaEdadEntreYMeses(tester, 0, 12);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''El tramo de edad se traduce a meses ('cachorro', 0, 12)''',
          success,
        );
      }
    });
    testWidgets('''El tramo de edad se traduce a meses ('joven', 13, 36)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''El tramo de edad se traduce a meses ('joven', 13, 36)''');
        await bddSetUp(tester);
        await elijoElTramoDeEdad(tester, 'joven');
        await elFiltroAcotaLaEdadEntreYMeses(tester, 13, 36);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''El tramo de edad se traduce a meses ('joven', 13, 36)''',
          success,
        );
      }
    });
    testWidgets('''El tramo de edad se traduce a meses ('adulto', 37, null)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''El tramo de edad se traduce a meses ('adulto', 37, null)''');
        await bddSetUp(tester);
        await elijoElTramoDeEdad(tester, 'adulto');
        await elFiltroAcotaLaEdadEntreYMeses(tester, 37, null);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''El tramo de edad se traduce a meses ('adulto', 37, null)''',
          success,
        );
      }
    });
  });
}
