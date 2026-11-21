import 'package:adoptapet/data/services/pet_recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: busco mascotas con {'un perro tranquilo para departamento'}
///
/// Llama al respaldo local directamente en lugar de a `rank`, que decide entre
/// IA y respaldo mirando si hay clave de Gemini: el resultado del escenario no
/// puede depender de que la máquina del CI tenga o no esa clave.
Future<void> buscoMascotasCon(WidgetTester tester, String consulta) async {
  Mundo.resultado = PetRecommendationService.localFallback(
    consulta,
    Mundo.catalogo,
    notice: PetRecommendationService.noAiNotice,
  );
}
