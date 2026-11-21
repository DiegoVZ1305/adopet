import 'package:adoptapet/data/services/pet_recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: la búsqueda avisa de que la IA no está configurada
Future<void> laBusquedaAvisaDeQueLaIaNoEstaConfigurada(
  WidgetTester tester,
) async {
  expect(Mundo.resultado.notice, PetRecommendationService.noAiNotice);
}
