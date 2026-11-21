import 'package:adoptapet/core/utils/auth_errors.dart';
import 'package:adoptapet/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.validateEmail', () {
    test('exige arroba y dominio con punto', () {
      // El caso que dejaba pasar la version anterior, que solo mirada si
      // habia un '@' en alguna parte.
      expect(Validators.validateEmail('a@'), isNotNull);
      expect(Validators.validateEmail('a@b'), isNotNull);
      expect(Validators.validateEmail('sinarroba.com'), isNotNull);
      expect(Validators.validateEmail('con espacio@correo.com'), isNotNull);
      expect(Validators.validateEmail('doble@@correo.com'), isNotNull);
    });

    test('acepta una direccion normal y recorta espacios', () {
      expect(Validators.validateEmail('persona@ejemplo.com'), isNull);
      expect(Validators.validateEmail('  persona@ejemplo.com  '), isNull);
      expect(Validators.validateEmail('nombre.apellido@sub.dominio.bo'), isNull);
    });

    test('distingue vacio de mal formado', () {
      expect(Validators.validateEmail(null), 'Ingrese su correo');
      expect(Validators.validateEmail('   '), 'Ingrese su correo');
      expect(Validators.validateEmail('malo'), 'Correo electrónico no válido');
    });
  });

  group('Validators.validatePassword', () {
    test('rechaza vacia y corta', () {
      expect(Validators.validatePassword(null), isNotNull);
      expect(Validators.validatePassword('12345'), isNotNull);
    });

    test('acepta desde el minimo', () {
      expect(Validators.validatePassword('123456'), isNull);
    });

    test('no recorta espacios: son parte de la contrasena', () {
      expect(Validators.validatePassword('      '), isNull);
    });
  });

  group('Validators.validateName', () {
    test('exige tres caracteres sin contar espacios', () {
      expect(Validators.validateName('Ab'), isNotNull);
      expect(Validators.validateName('  Ab  '), isNotNull);
      expect(Validators.validateName('Ana'), isNull);
    });
  });

  group('Validators.validatePasswordConfirmation', () {
    test('avisa si falta o no coincide', () {
      expect(Validators.validatePasswordConfirmation('secreto', ''),
          'Repita su contraseña');
      expect(Validators.validatePasswordConfirmation('secreto', 'otro'),
          'Las contraseñas no coinciden');
      expect(Validators.validatePasswordConfirmation('secreto', 'secreto'),
          isNull);
    });
  });

  group('Validators.firstError', () {
    test('devuelve el primer fallo y respeta el orden', () {
      expect(
        Validators.firstError([
          Validators.validateName('Ana'),
          Validators.validateEmail('malo'),
          Validators.validatePassword('123'),
        ]),
        'Correo electrónico no válido',
      );
    });

    test('null cuando todo pasa', () {
      expect(
        Validators.firstError([
          Validators.validateName('Ana'),
          Validators.validateEmail('ana@ejemplo.com'),
          Validators.validatePassword('123456'),
        ]),
        isNull,
      );
    });
  });

  group('translateAuthError', () {
    test('traduce los errores de Supabase que ve el usuario', () {
      expect(translateAuthError('Invalid login credentials'),
          'Correo o contraseña incorrectos');
      expect(translateAuthError('Email not confirmed'),
          contains('no está confirmado'));
      expect(translateAuthError('User already registered'),
          'Este correo ya está registrado');
      expect(translateAuthError('email rate limit exceeded'),
          'Demasiados intentos, espera un momento');
    });

    test('un mensaje mas preciso gana al generico "invalid"', () {
      // 'Invalid login credentials' contiene 'invalid'; si el caso generico
      // se evaluara primero, el usuario leeria "Correo no valido" al
      // equivocarse de contrasena.
      expect(translateAuthError('Invalid login credentials'),
          'Correo o contraseña incorrectos');
    });

    test('el codigo manda sobre el texto del mensaje', () {
      // Supabase devuelve 400 tanto para contrasena mala como para correo
      // sin confirmar: el codigo es lo que los distingue.
      expect(
        translateAuthError('Invalid login credentials',
            code: 'email_not_confirmed'),
        contains('no está confirmado'),
      );
      expect(
        translateAuthError('algo que no sabemos traducir',
            code: 'invalid_credentials'),
        'Correo o contraseña incorrectos',
      );
      // Sin codigo sigue funcionando por texto.
      expect(translateAuthError('Email not confirmed'),
          contains('no está confirmado'));
    });

    test('distingue proveedor apagado de verificacion de correo', () {
      // Son dos ajustes distintos del panel de Supabase y se confunden:
      // apagar "Enable email provider" da 422 al entrar y 400 al registrarse,
      // mientras que "Confirm email" encendido da 400 con otro codigo.
      expect(translateAuthError('Email logins are disabled',
              code: 'email_provider_disabled'),
          contains('Enable email provider'));
      expect(translateAuthError('Email not confirmed',
              code: 'email_not_confirmed'),
          isNot(contains('Enable email provider')));
    });

    test('un codigo desconocido no tapa la traduccion por texto', () {
      expect(
        translateAuthError('Invalid login credentials', code: 'algo_nuevo'),
        'Correo o contraseña incorrectos',
      );
    });

    test('deja pasar lo que no sabe traducir', () {
      expect(translateAuthError('algo raro del servidor'),
          'algo raro del servidor');
    });
  });
}
