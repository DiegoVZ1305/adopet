import '../../core/config/gemini_config.dart';
import '../models/pet.dart';
import '../models/pet_recommendation.dart';
import 'gemini_service.dart';
import 'pet_service.dart';

/// Busca mascotas a partir de una descripción en lenguaje natural.
class PetRecommendationService {
  PetRecommendationService({PetService? petService, GeminiService? gemini})
      : _petServiceDado = petService,
        _gemini = gemini ?? GeminiService();

  final PetService? _petServiceDado;

  /// Perezoso: construirlo toca Supabase, y [rank] no lo necesita.
  late final PetService _petService = _petServiceDado ?? PetService();

  final GeminiService _gemini;

  /// Cuántas mascotas se le describen al modelo como máximo.
  static const int catalogLimit = 60;

  /// Cuántas sugerencias se muestran como máximo.
  static const int maxResults = 8;

  /// Largo máximo de la descripción de cada mascota en el prompt.
  static const int _descriptionLimit = 240;

  static const String noAiNotice =
      'La búsqueda con IA no está configurada; estos resultados salen de una '
      'coincidencia por palabras clave.';

  static const String _localSummary =
      'Resultados aproximados por palabras clave.';

  /// Cierra el cliente HTTP de Gemini.
  void dispose() => _gemini.dispose();

  /// Lee el catálogo disponible y lo ordena según [query].
  Future<PetSearchResult> search(String query) async {
    final pets = await _petService.getPets();
    return rank(query: query, pets: pets);
  }

  /// Ordena [pets] según [query]. Separado de [search] para poder probarlo.
  Future<PetSearchResult> rank({
    required String query,
    required List<Pet> pets,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const PetSearchResult.empty(
        summary: 'Describe la mascota que buscas para empezar.',
      );
    }
    if (pets.isEmpty) {
      return const PetSearchResult.empty(
        summary: 'Ahora mismo no hay mascotas en adopción.',
      );
    }

    final catalog = pets.take(catalogLimit).toList();

    if (!GeminiConfig.isConfigured) {
      return localFallback(trimmed, catalog, notice: noAiNotice);
    }

    try {
      final json = await _gemini.generateJson(
        systemInstruction: systemInstruction,
        prompt: buildPrompt(query: trimmed, pets: catalog),
        responseSchema: responseSchema,
      );
      final result = parseResponse(json, catalog);
      if (result.isEmpty) {
        final local = localFallback(trimmed, catalog);
        if (local.isEmpty) return result;
        return PetSearchResult(
          summary: result.summary.isEmpty ? _localSummary : result.summary,
          recommendations: local.recommendations,
          usedAi: false,
        );
      }
      return result;
    } on GeminiException catch (e) {
      return localFallback(trimmed, catalog, notice: e.message);
    }
  }

  // Prompt

  static const String systemInstruction =
      'Eres el asistente de adopción de AdoPet. Recibes lo que busca una '
      'persona y un catálogo numerado de mascotas disponibles. Ordena las '
      'mascotas del catálogo que encajen con la petición, de la más adecuada '
      'a la menos adecuada. Reglas: usa únicamente el número de lista en '
      '"ref"; no repitas una mascota; devuelve como máximo $maxResults; '
      '"afinidad" es un entero de 0 a 100; "motivo" es una frase en español '
      'de máximo 160 caracteres que cite datos reales del catálogo. Nunca '
      'inventes razas, edades, temperamentos ni mascotas que no aparezcan en '
      'el catálogo. Si ninguna encaja, deja "recomendaciones" vacío y explica '
      'en "resumen" qué no se encontró. "resumen" es una frase breve en '
      'español.';

  static const Map<String, dynamic> responseSchema = {
    'type': 'OBJECT',
    'properties': {
      'resumen': {'type': 'STRING'},
      'recomendaciones': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'ref': {'type': 'INTEGER'},
            'afinidad': {'type': 'INTEGER'},
            'motivo': {'type': 'STRING'},
          },
          'required': ['ref', 'afinidad', 'motivo'],
          'propertyOrdering': ['ref', 'afinidad', 'motivo'],
        },
      },
    },
    'required': ['resumen', 'recomendaciones'],
    'propertyOrdering': ['resumen', 'recomendaciones'],
  };

  static String buildPrompt({required String query, required List<Pet> pets}) {
    return 'Petición de la persona:\n$query\n\n'
        'Catálogo disponible:\n${buildCatalog(pets)}';
  }

  /// Catálogo numerado desde 1: ese número es la referencia que usa el modelo.
  static String buildCatalog(List<Pet> pets) {
    final lines = <String>[];
    for (var i = 0; i < pets.length; i++) {
      final pet = pets[i];
      lines.add(
        '${i + 1}. ${pet.name} '
        '| especie: ${speciesLabel(pet.species)} '
        '| raza: ${_orUnknown(pet.breed)} '
        '| edad: ${pet.ageLabel} '
        '| sexo: ${genderLabel(pet.gender)} '
        '| descripción: ${_shorten(pet.description)}',
      );
    }
    return lines.join('\n');
  }

  static String speciesLabel(String species) => switch (species) {
        'dog' => 'perro',
        'cat' => 'gato',
        _ => 'otra especie',
      };

  static String genderLabel(String? gender) => switch (gender) {
        'male' => 'macho',
        'female' => 'hembra',
        _ => 'sin especificar',
      };

  static String _orUnknown(String? value) =>
      (value == null || value.trim().isEmpty) ? 'sin especificar' : value.trim();

  static String _shorten(String? value) {
    final text = (value ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return 'sin descripción';
    if (text.length <= _descriptionLimit) return text;
    return '${text.substring(0, _descriptionLimit)}…';
  }

  // Lectura de la respuesta

  /// Convierte la respuesta del modelo en mascotas reales del catálogo.
  static PetSearchResult parseResponse(
    Map<String, dynamic> json,
    List<Pet> pets,
  ) {
    final summary = (json['resumen'] as String? ?? '').trim();
    final raw = json['recomendaciones'];
    if (raw is! List) {
      return PetSearchResult.empty(summary: summary);
    }

    final seen = <int>{};
    final recommendations = <PetRecommendation>[];

    for (final item in raw) {
      if (item is! Map) continue;

      final ref = _asInt(item['ref']);
      if (ref == null || ref < 1 || ref > pets.length) continue;
      if (!seen.add(ref)) continue;

      final reason = (item['motivo'] as String? ?? '').trim();
      recommendations.add(PetRecommendation(
        pet: pets[ref - 1],
        score: (_asInt(item['afinidad']) ?? 0).clamp(0, 100),
        reason: reason.isEmpty ? 'Coincide con lo que buscas.' : reason,
      ));

      if (recommendations.length == maxResults) break;
    }

    return PetSearchResult(
      summary: summary,
      recommendations: recommendations,
      usedAi: true,
    );
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  // Respaldo local por palabras clave

  /// Coincidencia determinista para cuando la IA no está disponible.
  static PetSearchResult localFallback(
    String query,
    List<Pet> pets, {
    String? notice,
  }) {
    final normalized = normalize(query);
    final wantedSpecies = _speciesFromQuery(normalized);
    final wantedGender = _genderFromQuery(normalized);
    final wantedAge = _ageFromQuery(normalized);
    final tokens = keywords(normalized);

    final matches = <PetRecommendation>[];

    for (final pet in pets) {
      // Pedir perro y recibir gatos no es una coincidencia aproximada.
      if (wantedSpecies != null && pet.species != wantedSpecies) continue;
      if (wantedGender != null && pet.gender != wantedGender) continue;

      var score = 10;
      final reasons = <String>[];

      if (wantedSpecies != null) {
        score += 40;
        reasons.add('es ${speciesLabel(pet.species)}');
      }
      if (wantedGender != null) {
        score += 20;
        reasons.add('es ${genderLabel(pet.gender)}');
      }
      if (wantedAge != null && _matchesAge(pet, wantedAge)) {
        score += 20;
        reasons.add('tiene ${pet.ageLabel}');
      }

      final haystack = normalize(
        '${pet.name} ${pet.breed ?? ''} ${pet.description ?? ''}',
      );
      final hits =
          tokens.where((t) => mentions(haystack, t)).take(3).toList();
      score += hits.length * 12;
      if (hits.isNotEmpty) {
        reasons.add('su ficha menciona ${hits.join(', ')}');
      }

      matches.add(PetRecommendation(
        pet: pet,
        score: score.clamp(0, 100),
        reason: _buildLocalReason(reasons),
      ));
    }

    matches.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.pet.name.compareTo(b.pet.name);
    });

    final top = matches.take(maxResults).toList();

    return PetSearchResult(
      summary: top.isEmpty
          ? 'No se encontraron mascotas que coincidan con esa descripción.'
          : _localSummary,
      recommendations: top,
      usedAi: false,
      notice: notice,
    );
  }

  static String _buildLocalReason(List<String> reasons) {
    if (reasons.isEmpty) return 'Está disponible en adopción.';
    final text = reasons.length == 1
        ? reasons.first
        : '${reasons.take(reasons.length - 1).join(', ')} y ${reasons.last}';
    return '${text[0].toUpperCase()}${text.substring(1)}.';
  }

  /// Minúsculas y sin acentos, para comparar texto escrito de cualquier forma.
  static String normalize(String text) {
    const accents = {
      'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
      'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
      'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
      'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
      'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
      'ñ': 'n', 'ç': 'c',
    };
    var result = text.toLowerCase();
    accents.forEach((from, to) => result = result.replaceAll(from, to));
    return result;
  }

  static const Set<String> _stopWords = {
    'adoptar', 'adopcion', 'algo', 'alguna', 'alguno', 'animal', 'animales',
    'anos', 'aqui', 'busco', 'buscando', 'como', 'cual', 'cualquier', 'desde',
    'donde', 'ellos', 'esta', 'este', 'esto', 'gustaria', 'hace', 'hacer',
    'hola', 'mascota', 'mascotas', 'mucho', 'necesito', 'otra', 'otro', 'para',
    'pero', 'poco', 'porque', 'pueda', 'puede', 'quiero', 'quisiera', 'seria',
    'sobre', 'solo', 'tenga', 'tener', 'tiene', 'toda', 'todo', 'unas', 'unos',
  };

  /// Palabras con contenido de la consulta, ya normalizadas.
  static List<String> keywords(String normalizedQuery) {
    return normalizedQuery
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length > 3 && !_stopWords.contains(t))
        .toSet()
        .toList();
  }

  /// ¿Aparece [token] en el texto, aunque cambie el género o el plural?
  static bool mentions(String haystack, String token) {
    if (haystack.contains(token)) return true;
    final root = _root(token);
    return root.length >= 4 && haystack.contains(root);
  }

  static String _root(String token) {
    var root = token;
    if (root.length > 4 && root.endsWith('s')) {
      root = root.substring(0, root.length - 1);
    }
    if (root.length > 4 && 'aeiou'.contains(root[root.length - 1])) {
      root = root.substring(0, root.length - 1);
    }
    return root;
  }

  static const Map<String, List<String>> _speciesWords = {
    'dog': ['perro', 'perros', 'perrito', 'perrita', 'perra', 'canino', 'lomito'],
    'cat': ['gato', 'gatos', 'gatito', 'gatita', 'gata', 'felino', 'michi'],
    'other': ['conejo', 'hamster', 'ave', 'pajaro', 'tortuga', 'pez', 'roedor'],
  };

  static String? _speciesFromQuery(String normalized) {
    for (final entry in _speciesWords.entries) {
      if (entry.value.any((word) => _containsWord(normalized, word))) {
        return entry.key;
      }
    }
    return null;
  }

  static String? _genderFromQuery(String normalized) {
    for (final word in ['macho', 'machito', 'varon']) {
      if (_containsWord(normalized, word)) return 'male';
    }
    for (final word in ['hembra', 'hembrita']) {
      if (_containsWord(normalized, word)) return 'female';
    }
    return null;
  }

  static const Map<String, List<String>> _ageWords = {
    'cachorro': ['cachorro', 'cachorra', 'cachorrito', 'bebe'],
    'joven': ['joven', 'jovencito', 'juvenil'],
    'adulto': ['adulto', 'adulta', 'mayor', 'viejo', 'anciano', 'senior'],
  };

  static String? _ageFromQuery(String normalized) {
    for (final entry in _ageWords.entries) {
      if (entry.value.any((word) => _containsWord(normalized, word))) {
        return entry.key;
      }
    }
    return null;
  }

  static bool _matchesAge(Pet pet, String ageRange) {
    final months = pet.ageMonths;
    if (months == null) return false;
    return switch (ageRange) {
      'cachorro' => months <= 12,
      'joven' => months >= 13 && months <= 36,
      'adulto' => months >= 37,
      _ => false,
    };
  }

  /// Coincidencia de palabra completa, para que "gato" no active "gatos".
  static bool _containsWord(String haystack, String word) =>
      RegExp('(?<![a-z])${RegExp.escape(normalize(word))}(?![a-z])')
          .hasMatch(haystack);
}
