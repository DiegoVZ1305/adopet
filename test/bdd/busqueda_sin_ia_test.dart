// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['bdd'])
import 'package:bdd_widget_test/data_table.dart' as bdd;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bdd_hooks/hooks.dart';
import './../bdd_steps/el_catalogo_de_mascotas_disponibles.dart';
import './../bdd_steps/busco_mascotas_con.dart';
import './../bdd_steps/la_busqueda_responde_sin_ia.dart';
import './../bdd_steps/la_busqueda_avisa_de_que_la_ia_no_esta_configurada.dart';
import './../bdd_steps/la_primera_sugerencia_es.dart';
import './../bdd_steps/entre_las_sugerencias_no_aparece.dart';
import './../bdd_steps/hay_sugerencias.dart';
import './../bdd_steps/no_hay_sugerencias.dart';
import './../bdd_steps/el_resumen_es.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Búsqueda por descripción sin IA''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await elCatalogoDeMascotasDisponibles(
          tester,
          const bdd.DataTable([
            ['nombre', 'especie', 'sexo', 'meses', 'ficha'],
            [
              'Luna',
              'dog',
              'female',
              8,
              'Cachorra tranquila, ideal para departamento.'
            ],
            ['Simba', 'cat', 'male', 48, 'Gato adulto independiente.'],
            ['Rocky', 'dog', 'male', 60, 'Necesita jardín y mucho ejercicio.']
          ]));
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Pedir un perro no devuelve gatos''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Pedir un perro no devuelve gatos''');
        await bddSetUp(tester);
        await buscoMascotasCon(tester, 'un perro tranquilo para departamento');
        await laBusquedaRespondeSinIa(tester);
        await laBusquedaAvisaDeQueLaIaNoEstaConfigurada(tester);
        await laPrimeraSugerenciaEs(tester, 'Luna');
        await entreLasSugerenciasNoAparece(tester, 'Simba');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Pedir un perro no devuelve gatos''',
          success,
        );
      }
    });
    testWidgets('''Pedir una hembra descarta a los machos''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Pedir una hembra descarta a los machos''');
        await bddSetUp(tester);
        await buscoMascotasCon(tester, 'una hembra');
        await haySugerencias(tester, 1);
        await laPrimeraSugerenciaEs(tester, 'Luna');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Pedir una hembra descarta a los machos''',
          success,
        );
      }
    });
    testWidgets('''La ficha de la mascota también cuenta''', (tester) async {
      var success = true;
      try {
        await beforeEach('''La ficha de la mascota también cuenta''');
        await bddSetUp(tester);
        await buscoMascotasCon(tester, 'un perro con jardín y ejercicio');
        await laPrimeraSugerenciaEs(tester, 'Rocky');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''La ficha de la mascota también cuenta''',
          success,
        );
      }
    });
    testWidgets('''Si nada encaja se dice con claridad''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Si nada encaja se dice con claridad''');
        await bddSetUp(tester);
        await buscoMascotasCon(tester, 'un conejo');
        await noHaySugerencias(tester);
        await elResumenEs(tester,
            'No se encontraron mascotas que coincidan con esa descripción.');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Si nada encaja se dice con claridad''',
          success,
        );
      }
    });
  });
}
