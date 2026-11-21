import 'package:adoptapet/data/models/pet.dart';
import 'package:adoptapet/data/services/gemini_service.dart';
import 'package:adoptapet/data/services/pet_recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _catalog = [
  Pet(
    id: 'a',
    name: 'Luna',
    species: 'dog',
    breed: 'Mestiza',
    ageMonths: 8,
    gender: 'female',
    description: 'Cachorra tranquila, ideal para departamento.',
  ),
  Pet(
    id: 'b',
    name: 'Simba',
    species: 'cat',
    ageMonths: 48,
    gender: 'male',
    description: 'Gato adulto independiente.',
  ),
  Pet(
    id: 'c',
    name: 'Rocky',
    species: 'dog',
    ageMonths: 60,
    gender: 'male',
    description: 'Necesita jardín y mucho ejercicio.',
  ),
];

void main() {
  group('prompt enviado a Gemini', () {
    test('numera el catálogo y traduce especie, sexo y edad', () {
      final catalog = PetRecommendationService.buildCatalog(_catalog);
      final lines = catalog.split('\n');

      expect(lines, hasLength(3));
      expect(lines.first, startsWith('1. Luna'));
      expect(lines.first, contains('especie: perro'));
      expect(lines.first, contains('sexo: hembra'));
      expect(lines.first, contains('edad: 8 meses'));
      expect(lines[1], startsWith('2. Simba'));
      expect(lines[1], contains('raza: sin especificar'));
      expect(lines[2], startsWith('3. Rocky'));
    });

    test('el prompt incluye la petición y el catálogo', () {
      final prompt = PetRecommendationService.buildPrompt(
        query: 'busco un perro tranquilo',
        pets: _catalog,
      );
      expect(prompt, contains('busco un perro tranquilo'));
      expect(prompt, contains('1. Luna'));
    });
  });

  group('respuesta del modelo', () {
    test('convierte las referencias en mascotas del catálogo', () {
      final result = PetRecommendationService.parseResponse({
        'resumen': 'Dos opciones tranquilas',
        'recomendaciones': [
          {'ref': 1, 'afinidad': 92, 'motivo': 'Es cachorra y tranquila'},
          {'ref': 2, 'afinidad': 55, 'motivo': 'Gato independiente'},
        ],
      }, _catalog);

      expect(result.usedAi, isTrue);
      expect(result.summary, 'Dos opciones tranquilas');
      expect(result.recommendations.map((r) => r.pet.name), ['Luna', 'Simba']);
      expect(result.recommendations.first.score, 92);
      expect(result.recommendations.first.reason, 'Es cachorra y tranquila');
    });

    test('descarta referencias inválidas, repetidas y afinidades fuera de rango',
        () {
      final result = PetRecommendationService.parseResponse({
        'resumen': '',
        'recomendaciones': [
          {'ref': 9, 'afinidad': 99, 'motivo': 'Mascota inexistente'},
          {'ref': 0, 'afinidad': 99, 'motivo': 'Fuera de rango'},
          {'ref': 3, 'afinidad': 150, 'motivo': ''},
          {'ref': 3, 'afinidad': 80, 'motivo': 'Repetida'},
          'texto suelto',
        ],
      }, _catalog);

      expect(result.recommendations, hasLength(1));
      expect(result.recommendations.single.pet.name, 'Rocky');
      expect(result.recommendations.single.score, 100);
      expect(result.recommendations.single.reason, isNotEmpty);
    });

    test('una respuesta sin lista de recomendaciones queda vacía', () {
      final result = PetRecommendationService.parseResponse(
        {'resumen': 'Nada encaja', 'recomendaciones': null},
        _catalog,
      );
      expect(result.isEmpty, isTrue);
      expect(result.summary, 'Nada encaja');
    });
  });

  group('cliente de Gemini', () {
    test('une las partes de texto del primer candidato', () {
      final text = GeminiService.extractText({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': '{"resumen":'},
                {'text': '"ok"}'},
              ],
            },
          },
        ],
      });
      expect(text, '{"resumen":"ok"}');
    });

    test('una respuesta sin candidatos utilizables devuelve null', () {
      expect(GeminiService.extractText({'candidates': []}), isNull);
      expect(
        GeminiService.extractText({
          'candidates': [
            {'finishReason': 'SAFETY'},
          ],
        }),
        isNull,
      );
    });

    test('los códigos de error se traducen a mensajes legibles', () {
      expect(GeminiService.errorMessage(403, ''),
          contains('clave de Gemini no es válida'));
      expect(GeminiService.errorMessage(429, ''), contains('límite'));
      expect(GeminiService.errorMessage(503, ''), contains('saturado'));
      expect(GeminiService.errorMessage(418, ''), contains('418'));
      expect(
        GeminiService.errorMessage(
            400, '{"error":{"message":"Modelo no habilitado"}}'),
        'Modelo no habilitado',
      );
    });
  });

  group('respaldo local sin IA', () {
    test('respeta la especie pedida y explica la coincidencia', () {
      final result = PetRecommendationService.localFallback(
        'quiero un perro tranquilo',
        _catalog,
      );

      expect(result.usedAi, isFalse);
      expect(result.recommendations.map((r) => r.pet.species),
          everyElement('dog'));
      expect(result.recommendations.first.pet.name, 'Luna');
      expect(result.recommendations.first.reason, startsWith('Es perro'));
      expect(result.recommendations.first.reason, contains('tranquilo'));
    });

    test('la coincidencia ignora género y plural de las palabras', () {
      // La ficha de Luna dice "tranquila", la consulta dice "tranquilo".
      expect(PetRecommendationService.mentions('cachorra tranquila', 'tranquilo'),
          isTrue);
      expect(PetRecommendationService.mentions('necesita jardin', 'jardines'),
          isTrue);
      expect(PetRecommendationService.mentions('gato independiente', 'ruidoso'),
          isFalse);
    });

    test('la edad pedida sube la afinidad de quien la cumple', () {
      final result = PetRecommendationService.localFallback(
        'busco un cachorro',
        _catalog,
      );
      final luna = result.recommendations.firstWhere(
        (r) => r.pet.name == 'Luna',
      );
      final rocky = result.recommendations.firstWhere(
        (r) => r.pet.name == 'Rocky',
      );
      expect(luna.score, greaterThan(rocky.score));
    });

    test('el sexo pedido descarta a quien no corresponde', () {
      final result = PetRecommendationService.localFallback(
        'una hembra',
        _catalog,
      );
      expect(result.recommendations.map((r) => r.pet.name), ['Luna']);
    });

    test('sin coincidencias lo dice en el resumen', () {
      final result = PetRecommendationService.localFallback(
        'busco un conejo',
        _catalog,
      );
      expect(result.isEmpty, isTrue);
      expect(result.summary, contains('No se encontraron'));
    });

    test('ignora acentos y palabras sin contenido', () {
      expect(PetRecommendationService.normalize('Perrito Pequeño ÁÉÍÓÚ'),
          'perrito pequeno aeiou');
      expect(
        PetRecommendationService.keywords(
            PetRecommendationService.normalize('quiero una mascota tranquila')),
        ['tranquila'],
      );
    });
  });
}
