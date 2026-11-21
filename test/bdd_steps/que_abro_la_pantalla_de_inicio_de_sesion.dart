import 'package:adoptapet/presentation/screens/auth/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '_pantallas.dart';

/// Usage: que abro la pantalla de inicio de sesión
Future<void> queAbroLaPantallaDeInicioDeSesion(WidgetTester tester) =>
    abrirPantalla(tester, const LoginScreen());
