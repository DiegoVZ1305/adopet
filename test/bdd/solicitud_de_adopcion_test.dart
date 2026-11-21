// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['bdd'])
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../bdd_hooks/hooks.dart';
import './../bdd_steps/que_solicito_la_adopcion_de.dart';
import './../bdd_steps/la_solicitud_esta_pendiente.dart';
import './../bdd_steps/la_solicitud_no_esta_aprobada.dart';
import './../bdd_steps/la_solicitud_no_esta_rechazada.dart';
import './../bdd_steps/la_solicitud_se_muestra_como.dart';
import './../bdd_steps/la_solicitud_recuerda_la_mascota.dart';
import './../bdd_steps/el_refugio_resuelve_la_solicitud_como.dart';
import './../bdd_steps/la_solicitud_no_esta_pendiente.dart';
import './../bdd_steps/la_solicitud_esta_aprobada.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Solicitud de adopción''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await queSolicitoLaAdopcionDe(tester, 'Luna');
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''La solicitud nace pendiente''', (tester) async {
      var success = true;
      try {
        await beforeEach('''La solicitud nace pendiente''');
        await bddSetUp(tester);
        await laSolicitudEstaPendiente(tester);
        await laSolicitudNoEstaAprobada(tester);
        await laSolicitudNoEstaRechazada(tester);
        await laSolicitudSeMuestraComo(tester, 'Pendiente');
        await laSolicitudRecuerdaLaMascota(tester, 'Luna');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''La solicitud nace pendiente''',
          success,
        );
      }
    });
    group('''El refugio resuelve la solicitud''', () {
      testWidgets(
          '''Resolver la solicitud cambia su etiqueta ('approved', 'Aprobada')''',
          (tester) async {
        var success = true;
        try {
          await beforeEach(
              '''Resolver la solicitud cambia su etiqueta ('approved', 'Aprobada')''');
          await bddSetUp(tester);
          await elRefugioResuelveLaSolicitudComo(tester, 'approved');
          await laSolicitudNoEstaPendiente(tester);
          await laSolicitudSeMuestraComo(tester, 'Aprobada');
        } catch (_) {
          success = false;
          rethrow;
        } finally {
          await afterEach(
            '''Resolver la solicitud cambia su etiqueta ('approved', 'Aprobada')''',
            success,
          );
        }
      });
      testWidgets(
          '''Resolver la solicitud cambia su etiqueta ('rejected', 'Rechazada')''',
          (tester) async {
        var success = true;
        try {
          await beforeEach(
              '''Resolver la solicitud cambia su etiqueta ('rejected', 'Rechazada')''');
          await bddSetUp(tester);
          await elRefugioResuelveLaSolicitudComo(tester, 'rejected');
          await laSolicitudNoEstaPendiente(tester);
          await laSolicitudSeMuestraComo(tester, 'Rechazada');
        } catch (_) {
          success = false;
          rethrow;
        } finally {
          await afterEach(
            '''Resolver la solicitud cambia su etiqueta ('rejected', 'Rechazada')''',
            success,
          );
        }
      });
      testWidgets('''Aprobar excluye rechazar''', (tester) async {
        var success = true;
        try {
          await beforeEach('''Aprobar excluye rechazar''');
          await bddSetUp(tester);
          await elRefugioResuelveLaSolicitudComo(tester, 'approved');
          await laSolicitudEstaAprobada(tester);
          await laSolicitudNoEstaRechazada(tester);
        } catch (_) {
          success = false;
          rethrow;
        } finally {
          await afterEach(
            '''Aprobar excluye rechazar''',
            success,
          );
        }
      });
      testWidgets(
          '''Un estado desconocido se muestra tal cual en vez de romper''',
          (tester) async {
        var success = true;
        try {
          await beforeEach(
              '''Un estado desconocido se muestra tal cual en vez de romper''');
          await bddSetUp(tester);
          await elRefugioResuelveLaSolicitudComo(tester, 'cancelled');
          await laSolicitudSeMuestraComo(tester, 'cancelled');
          await laSolicitudNoEstaPendiente(tester);
        } catch (_) {
          success = false;
          rethrow;
        } finally {
          await afterEach(
            '''Un estado desconocido se muestra tal cual en vez de romper''',
            success,
          );
        }
      });
    });
  });
}
