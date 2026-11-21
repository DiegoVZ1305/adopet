import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: elijo el sexo {'female'}
Future<void> elijoElSexo(WidgetTester tester, String sexo) async {
  Mundo.filtro = Mundo.filtro.copyWith(gender: sexo);
}
