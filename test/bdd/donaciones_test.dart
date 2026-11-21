// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['bdd'])
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bdd_hooks/hooks.dart';
import './../bdd_steps/que_registro_una_donacion_de_bolivianos.dart';
import './../bdd_steps/la_donacion_esta_declarada.dart';
import './../bdd_steps/la_donacion_no_esta_confirmada.dart';
import './../bdd_steps/la_donacion_se_muestra_como.dart';
import './../bdd_steps/el_monto_se_muestra_como.dart';
import './../bdd_steps/el_refugio_pasa_la_donacion_a.dart';
import './../bdd_steps/la_donacion_esta_confirmada.dart';
import './../bdd_steps/la_donacion_no_esta_declarada.dart';
import './../bdd_steps/la_donacion_ya_no_es_igual_a_la_que_registre.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Registro de donaciones''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await queRegistroUnaDonacionDeBolivianos(tester, 150.0);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Una donación recién registrada queda por confirmar''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Una donación recién registrada queda por confirmar''');
        await bddSetUp(tester);
        await laDonacionEstaDeclarada(tester);
        await laDonacionNoEstaConfirmada(tester);
        await laDonacionSeMuestraComo(tester, 'Por confirmar');
        await elMontoSeMuestraComo(tester, 'Bs. 150.00');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Una donación recién registrada queda por confirmar''',
          success,
        );
      }
    });
    testWidgets('''El refugio confirma haber recibido el dinero''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''El refugio confirma haber recibido el dinero''');
        await bddSetUp(tester);
        await elRefugioPasaLaDonacionA(tester, 'confirmed');
        await laDonacionEstaConfirmada(tester);
        await laDonacionNoEstaDeclarada(tester);
        await laDonacionSeMuestraComo(tester, 'Confirmada');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''El refugio confirma haber recibido el dinero''',
          success,
        );
      }
    });
    testWidgets('''El refugio marca que el dinero no llegó''', (tester) async {
      var success = true;
      try {
        await beforeEach('''El refugio marca que el dinero no llegó''');
        await bddSetUp(tester);
        await elRefugioPasaLaDonacionA(tester, 'rejected');
        await laDonacionNoEstaConfirmada(tester);
        await laDonacionNoEstaDeclarada(tester);
        await laDonacionSeMuestraComo(tester, 'No recibida');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''El refugio marca que el dinero no llegó''',
          success,
        );
      }
    });
    testWidgets(
        '''Cambiar de estado cuenta como otra donación para los reportes''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Cambiar de estado cuenta como otra donación para los reportes''');
        await bddSetUp(tester);
        await elRefugioPasaLaDonacionA(tester, 'confirmed');
        await laDonacionYaNoEsIgualALaQueRegistre(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Cambiar de estado cuenta como otra donación para los reportes''',
          success,
        );
      }
    });
  });
}
