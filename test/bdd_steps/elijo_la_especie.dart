import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: elijo la especie {'dog'}
Future<void> elijoLaEspecie(WidgetTester tester, String especie) async {
  Mundo.filtro = Mundo.filtro.copyWith(species: especie);
}
