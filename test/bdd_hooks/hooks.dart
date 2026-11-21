import 'dart:async';

import '../bdd_steps/_mundo.dart';

/// Ganchos que bdd_widget_test llama alrededor de cada escenario.
abstract class Hooks {
  const Hooks._();

  /// El estado compartido se limpia antes de cada escenario.
  ///
  /// [Mundo] usa campos estáticos, que sobreviven de un test al siguiente
  /// dentro del mismo archivo. Sin este reinicio un escenario podría pasar
  /// leyendo lo que dejó el anterior, que es justo el fallo que no se ve.
  static FutureOr<void> beforeEach(String title, [List<String>? tags]) {
    Mundo.reiniciar();
  }

  static FutureOr<void> beforeAll() {}

  static FutureOr<void> afterEach(
    String title,
    bool success, [
    List<String>? tags,
  ]) {
    Mundo.reiniciar();
  }

  static FutureOr<void> afterAll() {}
}
