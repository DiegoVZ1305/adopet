import 'package:flutter_test/flutter_test.dart';

/// Usage: veo el texto {'Ingrese su correo'}
Future<void> veoElTexto(WidgetTester tester, String texto) async {
  expect(find.text(texto), findsOneWidget);
}
