import 'package:adoptapet/data/models/donation.dart';
import 'package:flutter_test/flutter_test.dart';

import '_datos.dart';
import '_mundo.dart';

/// Usage: que registro una donación de {150.0} bolivianos
Future<void> queRegistroUnaDonacionDeBolivianos(
  WidgetTester tester,
  num monto,
) async {
  // 'declared' es el estado con el que nace en la base: la app no confirma la
  // transferencia con el banco, solo registra lo que declara la persona.
  final donacion = Donation(
    id: 'donacion-1',
    userId: 'adoptante-1',
    shelterId: 'refugio-1',
    amount: monto.toDouble(),
    currency: 'BOB',
    status: 'declared',
    createdAt: fechaDeReferencia,
  );
  Mundo.donacion = donacion;
  Mundo.donacionRegistrada = donacion;
}
