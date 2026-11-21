import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/config/gemini_config.dart';

/// Error con un mensaje ya listo para mostrarse al usuario.
class GeminiException implements Exception {
  final String message;
  const GeminiException(this.message);

  @override
  String toString() => message;
}

/// Cliente mínimo de la API de Gemini: una sola llamada que devuelve JSON.
class GeminiService {
  GeminiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Pide a Gemini una respuesta que cumpla [responseSchema] y la decodifica.
  Future<Map<String, dynamic>> generateJson({
    required String systemInstruction,
    required String prompt,
    required Map<String, dynamic> responseSchema,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    if (!GeminiConfig.isConfigured) {
      throw const GeminiException('La búsqueda con IA todavía no está configurada');
    }

    final http.Response response;
    try {
      response = await _client
          .post(
            GeminiConfig.generateContentUri,
            headers: {
              'x-goog-api-key': GeminiConfig.apiKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {'text': systemInstruction},
                ],
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
              'generationConfig': {
                // Poca creatividad: queremos que respete el catálogo.
                'temperature': 0.2,
                'responseMimeType': 'application/json',
                'responseSchema': responseSchema,
                // Sin razonar, para que la espera sea menor. Solo la
                // familia 2.5 acepta este campo.
                if (GeminiConfig.sendsThinkingBudget)
                  'thinkingConfig': {'thinkingBudget': 0},
              },
            }),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw GeminiException(
          'El servicio de IA tardó más de ${timeout.inSeconds} s en responder');
    } on Exception catch (e) {
      // El mensaje de pantalla es corto a proposito, pero sin esto la causa
      // real se perdia: en web casi siempre es la peticion bloqueada por el
      // navegador o una cabecera invalida.
      debugPrint('Gemini: fallo al contactar (${e.runtimeType}): $e');
      debugPrint('Gemini: URL ${GeminiConfig.generateContentUri}');
      // Sin mostrar la clave: solo lo que hace falta para ver si llego
      // entera y limpia desde env.json.
      debugPrint('Gemini: clave de ${GeminiConfig.apiKey.length} caracteres');
      throw const GeminiException('No se pudo contactar al servicio de IA');
    }

    if (response.statusCode != 200) {
      throw GeminiException(errorMessage(response.statusCode, response.body));
    }

    // bodyBytes + utf8 para no romper los acentos de las respuestas.
    final Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } on Exception {
      throw const GeminiException('El servicio de IA devolvió una respuesta ilegible');
    }

    final text = extractText(body);
    if (text == null || text.trim().isEmpty) {
      throw const GeminiException('El servicio de IA no devolvió resultados');
    }

    try {
      return jsonDecode(text) as Map<String, dynamic>;
    } on Exception {
      throw const GeminiException('El servicio de IA devolvió un formato inesperado');
    }
  }

  /// Junta las partes de texto del primer candidato.
  static String? extractText(Map<String, dynamic> body) {
    final candidates = body['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;

    final first = candidates.first;
    if (first is! Map) return null;

    final content = first['content'];
    if (content is! Map) return null;

    final parts = content['parts'];
    if (parts is! List) return null;

    final text = parts
        .whereType<Map>()
        .map((part) => part['text'])
        .whereType<String>()
        .join();

    return text.isEmpty ? null : text;
  }

  /// Traduce los códigos de la API a algo entendible en pantalla.
  static String errorMessage(int statusCode, String body) {
    final detail = _errorDetail(body);
    switch (statusCode) {
      case 400:
        return detail ?? 'La consulta a la IA no es válida';
      case 401:
      case 403:
        return 'La clave de Gemini no es válida o no tiene permisos';
      case 429:
        return 'Se alcanzó el límite de consultas a la IA, intenta más tarde';
      case 500:
      case 503:
        return 'El servicio de IA está saturado, intenta en un momento';
      default:
        return 'Error del servicio de IA ($statusCode)';
    }
  }

  static String? _errorDetail(String body) {
    try {
      final json = jsonDecode(body);
      if (json is Map && json['error'] is Map) {
        final message = (json['error'] as Map)['message'];
        if (message is String && message.trim().isNotEmpty) return message.trim();
      }
    } on Exception {
      return null;
    }
    return null;
  }

  void dispose() => _client.close();
}
