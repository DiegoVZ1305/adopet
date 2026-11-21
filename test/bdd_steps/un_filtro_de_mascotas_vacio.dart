import 'package:adoptapet/data/models/pet_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: un filtro de mascotas vacío
Future<void> unFiltroDeMascotasVacio(WidgetTester tester) async {
  Mundo.filtro = const PetFilter();
}
