import 'package:flutter_test/flutter_test.dart';

/// Usage: no veo el texto {'Ingrese su correo'}
Future<void> noVeoElTexto(WidgetTester tester, String texto) async {
  expect(find.text(texto), findsNothing);
}
