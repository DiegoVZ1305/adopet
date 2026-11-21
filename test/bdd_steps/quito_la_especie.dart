import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: quito la especie
Future<void> quitoLaEspecie(WidgetTester tester) async {
  Mundo.filtro = Mundo.filtro.copyWith(clearSpecies: true);
}
