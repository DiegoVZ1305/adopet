// Imprime el Cucumber JSON en la terminal, al estilo del formateador
// "pretty" de Cucumber: cada feature con sus escenarios y cada escenario con
// sus pasos, en verde, rojo o gris.
//
// Existe porque los reporters de `flutter test` no sirven para leer una
// ejecucion BDD: el de por defecto reescribe una sola linea, y `expanded`
// imprime la ruta absoluta del archivo en cada linea y entremezcla las suites,
// que corren en paralelo. Ninguno de los dos muestra los pasos, que es
// justamente lo que se quiere ver de un escenario.
//
// Uso:
//   dart run tool/cucumber_pretty.dart build/reports/cucumber.json
//
// Sale con codigo 1 si algun escenario fallo, para poder encadenarlo.

import 'dart:convert';
import 'dart:io';

/// Cuantas lineas del volcado de un fallo se imprimen antes de cortar.
const int _maxLineasDeError = 12;

void main(List<String> args) {
  if (args.isEmpty || args.length > 2) {
    stderr.writeln(
      'Uso: dart run tool/cucumber_pretty.dart <cucumber.json> [--sin-color]',
    );
    exit(64); // EX_USAGE
  }

  final entrada = File(args[0]);
  if (!entrada.existsSync()) {
    stderr.writeln('No existe el Cucumber JSON: ${entrada.path}');
    exit(66); // EX_NOINPUT
  }

  // NO_COLOR es la convencion para desactivarlo desde el entorno; y sin
  // terminal (una tuberia, o la consola de Jenkins) los codigos ANSI se
  // verian como basura en vez de como color.
  final color =
      args.length < 2 &&
      !Platform.environment.containsKey('NO_COLOR') &&
      stdout.supportsAnsiEscapes;

  final features = (jsonDecode(entrada.readAsStringSync()) as List)
      .cast<Map<String, Object?>>();

  final pintar = _Pintor(color);
  var escenarios = 0;
  var escenariosEnRojo = 0;
  final pasosPorEstado = <String, int>{};
  var nanos = 0;

  for (final feature in features) {
    stdout.writeln();
    stdout.writeln(
      pintar.titulo(
        '${feature['keyword'] ?? 'Feature'}: ${feature['name'] ?? ''}',
      ),
    );
    stdout.writeln(pintar.tenue('  ${feature['uri'] ?? ''}'));

    for (final escenario in _lista(feature['elements'])) {
      escenarios++;
      final pasos = _lista(escenario['steps']);
      final falla = pasos.any((p) => _estado(p) == 'failed');
      if (falla) escenariosEnRojo++;

      stdout.writeln();
      stdout.writeln(
        '  ${pintar.marca(falla ? 'failed' : 'passed')} '
        '${pintar.negrita('${escenario['keyword'] ?? 'Scenario'}: '
        '${escenario['name'] ?? ''}')}',
      );

      for (final paso in pasos) {
        final estado = _estado(paso);
        pasosPorEstado[estado] = (pasosPorEstado[estado] ?? 0) + 1;
        nanos += _duracion(paso);

        final clave = (paso['keyword'] as String? ?? '').trim();
        stdout.writeln(
          '      ${pintar.marca(estado)} '
          '${pintar.porEstado(estado, '$clave ${paso['name'] ?? ''}')}',
        );

        for (final linea in _tabla(_lista(paso['rows']))) {
          stdout.writeln(pintar.tenue('          $linea'));
        }

        final error = (paso['result'] as Map?)?['error_message'] as String?;
        if (error != null && error.trim().isNotEmpty) {
          // El volcado de flutter_test ronda las 30 lineas: el valor esperado
          // y el obtenido salen al principio, y el resto es pila. En la
          // terminal se corta; completo esta en el reporte HTML y en el JSON.
          final lineas = error.trim().split('\n');
          for (final linea in lineas.take(_maxLineasDeError)) {
            stdout.writeln(pintar.rojo('          $linea'));
          }
          if (lineas.length > _maxLineasDeError) {
            stdout.writeln(
              pintar.tenue(
                '          … ${lineas.length - _maxLineasDeError} lineas mas '
                '(reporte completo en build/reports/cucumber-html/)',
              ),
            );
          }
        }
      }
    }
  }

  final pasos = pasosPorEstado.values.fold(0, (a, b) => a + b);
  final segundos = (nanos / 1000000000).toStringAsFixed(1);

  stdout.writeln();
  stdout.writeln(pintar.tenue('─' * 64));
  stdout.writeln(
    '${features.length} features · '
    '$escenarios escenarios (${pintar.verde('${escenarios - escenariosEnRojo} ✔')}'
    '${escenariosEnRojo > 0 ? ', ${pintar.rojo('$escenariosEnRojo ✘')}' : ''}) · '
    '$pasos pasos · ${segundos}s',
  );

  exit(escenariosEnRojo == 0 ? 0 : 1);
}

List<Map<String, Object?>> _lista(Object? valor) =>
    (valor as List? ?? const []).cast<Map<String, Object?>>();

/// Las filas de una tabla, con las columnas alineadas como en el `.feature`.
///
/// Cucumber alinea las columnas al ancho de su celda mas larga; sin eso una
/// tabla de catalogo se lee como una lista de palabras sueltas.
List<String> _tabla(List<Map<String, Object?>> filas) {
  final celdas = [
    for (final fila in filas)
      (fila['cells'] as List? ?? const []).cast<String>(),
  ];
  if (celdas.isEmpty) return const [];

  final columnas = celdas.fold(0, (max, f) => f.length > max ? f.length : max);
  final anchos = List.filled(columnas, 0);
  for (final fila in celdas) {
    for (var i = 0; i < fila.length; i++) {
      if (fila[i].length > anchos[i]) anchos[i] = fila[i].length;
    }
  }

  return [
    for (final fila in celdas)
      '| ${[for (var i = 0; i < columnas; i++) (i < fila.length ? fila[i] : '').padRight(anchos[i])].join(' | ')} |',
  ];
}

String _estado(Map<String, Object?> paso) =>
    (paso['result'] as Map?)?['status'] as String? ?? 'undefined';

int _duracion(Map<String, Object?> paso) =>
    ((paso['result'] as Map?)?['duration'] as num?)?.toInt() ?? 0;

/// Colores ANSI, o texto pelado si la terminal no los admite.
class _Pintor {
  const _Pintor(this.color);
  final bool color;

  static const _reset = '\x1B[0m';
  static const _verde = '\x1B[32m';
  static const _rojo = '\x1B[31m';
  static const _gris = '\x1B[90m';
  static const _cian = '\x1B[36m';
  static const _negrita = '\x1B[1m';

  String _en(String codigo, String texto) =>
      color ? '$codigo$texto$_reset' : texto;

  String titulo(String t) => _en('$_negrita$_cian', t);
  String negrita(String t) => _en(_negrita, t);
  String tenue(String t) => _en(_gris, t);
  String verde(String t) => _en(_verde, t);
  String rojo(String t) => _en(_rojo, t);

  String marca(String estado) => switch (estado) {
    'passed' => _en(_verde, '✔'),
    'failed' => _en(_rojo, '✘'),
    'skipped' => _en(_gris, '–'),
    _ => _en(_gris, '?'),
  };

  String porEstado(String estado, String texto) => switch (estado) {
    'failed' => _en(_rojo, texto),
    'skipped' => _en(_gris, texto),
    _ => texto,
  };
}
