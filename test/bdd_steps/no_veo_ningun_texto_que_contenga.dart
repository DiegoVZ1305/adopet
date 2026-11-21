import 'package:flutter_test/flutter_test.dart';

/// Usage: no veo ningún texto que contenga {'Olvidaste'}
///
/// Comprueba la ausencia de una función entera —recuperar la contraseña— sin
/// depender de cómo esté redactado el enlace.
Future<void> noVeoNingunTextoQueContenga(
  WidgetTester tester,
  String fragmento,
) async {
  expect(find.textContaining(fragmento, findRichText: true), findsNothing);
}
