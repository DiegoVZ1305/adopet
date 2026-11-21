import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: se le cambia el rol a {'refugio'}
Future<void> seLeCambiaElRolA(WidgetTester tester, String rol) async {
  Mundo.perfil = Mundo.perfil.copyWith(role: rol);
}
