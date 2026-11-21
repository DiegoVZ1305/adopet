import 'package:adoptapet/data/models/adoption_request.dart';
import 'package:flutter_test/flutter_test.dart';

import '_datos.dart';
import '_mundo.dart';

/// Usage: que solicito la adopción de {'Luna'}
Future<void> queSolicitoLaAdopcionDe(
  WidgetTester tester,
  String mascota,
) async {
  Mundo.solicitud = AdoptionRequest(
    id: 'solicitud-1',
    userId: 'adoptante-1',
    petId: 'mascota-1',
    shelterId: 'refugio-1',
    status: 'pending',
    message: 'Tengo patio y tiempo para pasearla.',
    createdAt: fechaDeReferencia,
    petName: mascota,
    petSpecies: 'dog',
    shelterName: 'Refugio de prueba',
  );
}
