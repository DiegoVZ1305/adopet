import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: elijo el tramo de edad {'joven'}
Future<void> elijoElTramoDeEdad(WidgetTester tester, String tramo) async {
  Mundo.filtro = Mundo.filtro.copyWith(ageRange: tramo);
}
