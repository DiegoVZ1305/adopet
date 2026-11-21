import 'package:adoptapet/presentation/screens/auth/register_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '_pantallas.dart';

/// Usage: que abro la pantalla de registro
Future<void> queAbroLaPantallaDeRegistro(WidgetTester tester) =>
    abrirPantalla(tester, const RegisterScreen());
