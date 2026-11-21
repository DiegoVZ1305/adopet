class GeminiConfig {
  /// Clave de Google AI Studio. Se inyecta al compilar, igual que ORS_API_KEY:
  ///
  /// Se recorta: un espacio o un salto de linea al pegarla en `env.json`
  /// deja la cabecera `x-goog-api-key` con un caracter invalido y el
  /// cliente falla antes de enviar la peticion.
  static final String apiKey =
      const String.fromEnvironment('GEMINI_API_KEY').trim();

  /// Modelo barato y rápido, suficiente para ordenar un catálogo corto.
  ///
  /// `gemini-2.5-flash-lite` ya no se sirve a cuentas nuevas: aparece en
  /// ListModels pero `generateContent` responde 404 pidiendo que se use
  /// el 3.5. Se puede apuntar a otro sin tocar código con
  /// `--dart-define=GEMINI_MODEL=...`.
  static final String model = const String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  ).trim();

  /// `thinkingConfig` solo lo acepta la familia 2.5.
  ///
  /// Enviarlo a un modelo 3.x devuelve 400 `INVALID_ARGUMENT` sin decir
  /// qué campo sobra, así que se omite salvo cuando sirve.
  static bool get sendsThinkingBudget => model.startsWith('gemini-2.5');

  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  /// Sin clave la búsqueda sigue funcionando, pero con coincidencia local.
  static bool get isConfigured => apiKey.isNotEmpty;

  static Uri get generateContentUri =>
      Uri.parse('$_baseUrl/models/$model:generateContent');
}
