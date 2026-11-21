import 'package:adoptapet/core/config/gemini_config.dart';
import 'package:adoptapet/core/config/query_limits.dart';
import 'package:adoptapet/core/utils/pet_labels.dart';
import 'package:adoptapet/data/services/auth_service.dart';
import 'package:adoptapet/data/services/meeting_service.dart';
import 'package:adoptapet/data/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StorageService: rutas', () {
    test('cada tipo de imagen va a su carpeta', () {
      expect(StorageService.avatarPath('u1', 'png'), 'avatars/u1/avatar.png');
      expect(StorageService.shelterCoverPath('s1', 'png'),
          'shelters/s1/cover.png');
      expect(StorageService.shelterQrPath('s1', 'png'), 'shelters/s1/qr.png');
    });

    test('la ruta es fija, asi la foto nueva reemplaza a la anterior', () {
      // Dos subidas del mismo usuario dan la misma ruta: con upsert eso
      // sustituye el archivo en lugar de dejar huerfanos en el bucket.
      expect(
        StorageService.avatarPath('u1', 'jpg'),
        StorageService.avatarPath('u1', 'jpg'),
      );
    });

    test('la extension se normaliza', () {
      expect(StorageService.normalizeExt('PNG'), 'png');
      expect(StorageService.normalizeExt('.JPG'), 'jpg');
      expect(StorageService.normalizeExt(' jpeg '), 'jpeg');
      expect(StorageService.avatarPath('u1', '.PNG'), 'avatars/u1/avatar.png');
    });
  });

  group('StorageService: tipo de contenido', () {
    test('jpg se envia como image/jpeg', () {
      // image/jpg no es un tipo valido y algunos navegadores lo descargan
      // en lugar de mostrarlo.
      expect(StorageService.mimeFor('jpg'), 'image/jpeg');
      expect(StorageService.mimeFor('JPG'), 'image/jpeg');
    });

    test('el resto mantiene su extension', () {
      expect(StorageService.mimeFor('png'), 'image/png');
      expect(StorageService.mimeFor('webp'), 'image/webp');
      expect(StorageService.mimeFor('jpeg'), 'image/jpeg');
    });
  });

  group('AuthFailure', () {
    test('lleva el mensaje traducido y el codigo original', () {
      const f = AuthFailure('Correo o contraseña incorrectos',
          code: 'invalid_credentials');
      expect(f.message, 'Correo o contraseña incorrectos');
      expect(f.code, 'invalid_credentials');
      // El toString va a los logs: tiene que incluir el codigo.
      expect(f.toString(), contains('invalid_credentials'));
    });
  });

  group('QueryLimits', () {
    test('ningun limite llega al techo de PostgREST', () {
      // PostgREST corta en 1000 filas por su cuenta y sin avisar: los
      // limites propios tienen que quedar por debajo para que el recorte
      // sea una decision nuestra.
      for (final limite in [
        QueryLimits.catalog,
        QueryLimits.userList,
        QueryLimits.messages,
        QueryLimits.adminTable,
      ]) {
        expect(limite, greaterThan(0));
        expect(limite, lessThan(1000));
      }
    });
  });

  group('PetLabels: codigos del catalogo', () {
    test('cada codigo tiene etiqueta propia', () {
      // Si se añade una especie en catalog.species hay que añadirla aqui,
      // o la pantalla muestra el codigo crudo. Esta prueba lo detecta.
      for (final code in PetLabels.speciesCodes) {
        expect(PetLabels.species(code), isNot(code),
            reason: 'falta la etiqueta de "$code"');
      }
      for (final code in PetLabels.genderCodes) {
        expect(PetLabels.gender(code), isNot(code),
            reason: 'falta la etiqueta de "$code"');
      }
    });

    test('un codigo desconocido se devuelve tal cual', () {
      expect(PetLabels.species('hamster'), 'hamster');
    });

    test('value() formatea segun la columna', () {
      expect(PetLabels.value('species', 'cat'), 'Gato');
      expect(PetLabels.value('age_months', 18), '1 año');
      expect(PetLabels.value('age_months', 5), '5 meses');
      expect(PetLabels.value('is_adopted', true), 'Ya fue adoptado');
      expect(PetLabels.value('vaccinated', false), 'No');
      expect(PetLabels.value('breed', null), '');
    });
  });

  group('MeetingService.validarFecha', () {
    final ahora = DateTime(2026, 11, 20, 15, 0);

    test('acepta una fecha futura', () {
      expect(
        () => MeetingService.validarFecha(
            DateTime(2026, 11, 20, 15, 1), ahora: ahora),
        returnsNormally,
      );
    });

    test('rechaza hoy a una hora ya pasada', () {
      // El caso que se colaba: el selector de fecha permite hoy y el de
      // hora no mira el reloj.
      expect(
        () => MeetingService.validarFecha(
            DateTime(2026, 11, 20, 9, 0), ahora: ahora),
        throwsArgumentError,
      );
    });

    test('rechaza el instante exacto de ahora', () {
      expect(
        () => MeetingService.validarFecha(ahora, ahora: ahora),
        throwsArgumentError,
      );
    });

    test('rechaza un dia anterior', () {
      expect(
        () => MeetingService.validarFecha(
            DateTime(2026, 11, 19, 23, 59), ahora: ahora),
        throwsArgumentError,
      );
    });
  });

  group('GeminiConfig', () {
    test('el modelo por omision no es uno retirado', () {
      // gemini-2.5-flash-lite sigue apareciendo en ListModels pero
      // generateContent devuelve 404 a las cuentas nuevas.
      expect(GeminiConfig.model, isNot('gemini-2.5-flash-lite'));
      expect(GeminiConfig.model, isNotEmpty);
    });

    test('thinkingConfig solo se envia a la familia 2.5', () {
      // Mandarlo a un modelo 3.x da 400 INVALID_ARGUMENT sin decir que
      // campo sobra; costo tres pruebas aislarlo.
      expect(GeminiConfig.sendsThinkingBudget,
          GeminiConfig.model.startsWith('gemini-2.5'));
    });

    test('la URL apunta al modelo configurado', () {
      final uri = GeminiConfig.generateContentUri;
      expect(uri.host, 'generativelanguage.googleapis.com');
      expect(uri.path, endsWith('/models/${GeminiConfig.model}:generateContent'));
    });

    test('la IA esta activa solo si hay clave', () {
      // La regla, no la ausencia: las pruebas tambien se pueden lanzar con
      // --dart-define-from-file=env.json y entonces si hay clave.
      expect(GeminiConfig.isConfigured, GeminiConfig.apiKey.isNotEmpty);
    });
  });
}
