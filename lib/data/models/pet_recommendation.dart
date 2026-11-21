import 'pet.dart';

/// Una mascota sugerida junto con la razón por la que encaja en la búsqueda.
class PetRecommendation {
  final Pet pet;

  /// Afinidad de 0 a 100 con lo que pidió la persona.
  final int score;

  /// Explicación corta y en español de la coincidencia.
  final String reason;

  const PetRecommendation({
    required this.pet,
    required this.score,
    required this.reason,
  });

  String get scoreLabel => '$score%';
}

/// Resultado completo de una búsqueda por descripción.
class PetSearchResult {
  /// Resumen general de la búsqueda.
  final String summary;

  final List<PetRecommendation> recommendations;

  /// `false` cuando se respondió con la coincidencia local de respaldo.
  final bool usedAi;

  /// Aviso a mostrar cuando la IA no estaba disponible.
  final String? notice;

  const PetSearchResult({
    required this.summary,
    required this.recommendations,
    required this.usedAi,
    this.notice,
  });

  const PetSearchResult.empty({this.summary = '', this.notice})
      : recommendations = const [],
        usedAi = false;

  bool get isEmpty => recommendations.isEmpty;
}
