import 'package:flutter_test/flutter_test.dart';

import '_datos.dart';
import '_mundo.dart';

/// Usage: el refugio pasa la donación a {'confirmed'}
Future<void> elRefugioPasaLaDonacionA(
  WidgetTester tester,
  String estado,
) async {
  Mundo.donacion = conEstado(Mundo.donacion, estado);
}
