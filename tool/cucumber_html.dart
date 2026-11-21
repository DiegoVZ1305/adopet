// Genera un reporte HTML a partir del Cucumber JSON.
//
// El plugin cucumber-reports de Jenkins dibuja su propio reporte, pero hay que
// instalarlo. Este script cubre el caso de no tenerlo: produce un HTML que
// `publishHTML` (plugin htmlpublisher) sirve tal cual, y que también se abre
// desde el disco sin nada más.
//
// Dos decisiones que vienen impuestas por Jenkins:
//
//   * El CSS va en un archivo aparte, no en un `<style>`. La cabecera
//     Content-Security-Policy con que Jenkins sirve los archivos del
//     workspace es `default-src 'none'; style-src 'self'`: una hoja del mismo
//     origen sí carga, pero el CSS incrustado se descarta y el reporte
//     saldría sin formato.
//   * Para plegar los escenarios se usa `<details>`, que es HTML y no
//     JavaScript. Esa misma cabecera bloquea cualquier script.
//
// Uso:
//   dart run tool/cucumber_html.dart \
//       build/reports/cucumber.json build/reports/cucumber-html

import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Uso: dart run tool/cucumber_html.dart '
      '<cucumber.json> <directorio-de-salida>',
    );
    exit(64); // EX_USAGE
  }

  final entrada = File(args[0]);
  if (!entrada.existsSync()) {
    stderr.writeln('No existe el Cucumber JSON: ${entrada.path}');
    exit(66); // EX_NOINPUT
  }

  final destino = Directory(args[1])..createSync(recursive: true);
  final features = (jsonDecode(entrada.readAsStringSync()) as List)
      .cast<Map<String, Object?>>();

  final resumen = _Resumen.de(features);

  File(
    '${destino.path}/index.html',
  ).writeAsStringSync(_html(features, resumen));
  File('${destino.path}/estilo.css').writeAsStringSync(_css);

  stdout.writeln('Reporte HTML: ${destino.path}/index.html');
  stdout.writeln(
    '  ${resumen.escenarios} escenarios '
    '(${resumen.escenariosOk} en verde, ${resumen.escenariosFallidos} en '
    'rojo), ${resumen.pasos} pasos, ${resumen.segundos}s.',
  );
}

// -- Cuentas -----------------------------------------------------------------

class _Resumen {
  _Resumen({
    required this.features,
    required this.escenarios,
    required this.escenariosOk,
    required this.escenariosFallidos,
    required this.pasos,
    required this.pasosPorEstado,
    required this.nanos,
  });

  final int features;
  final int escenarios;
  final int escenariosOk;
  final int escenariosFallidos;
  final int pasos;
  final Map<String, int> pasosPorEstado;
  final int nanos;

  String get segundos => (nanos / 1000000000).toStringAsFixed(1);

  bool get todoEnVerde => escenariosFallidos == 0 && escenarios > 0;

  static _Resumen de(List<Map<String, Object?>> features) {
    var escenarios = 0;
    var fallidos = 0;
    var pasos = 0;
    var nanos = 0;
    final porEstado = <String, int>{};

    for (final feature in features) {
      for (final escenario in _elementos(feature)) {
        escenarios++;
        var falla = false;
        for (final paso in _pasos(escenario)) {
          pasos++;
          final estado = _estado(paso);
          porEstado[estado] = (porEstado[estado] ?? 0) + 1;
          nanos += _duracion(paso);
          if (estado == 'failed') falla = true;
        }
        if (falla) fallidos++;
      }
    }

    return _Resumen(
      features: features.length,
      escenarios: escenarios,
      escenariosOk: escenarios - fallidos,
      escenariosFallidos: fallidos,
      pasos: pasos,
      pasosPorEstado: porEstado,
      nanos: nanos,
    );
  }
}

List<Map<String, Object?>> _elementos(Map<String, Object?> feature) =>
    (feature['elements'] as List? ?? const []).cast<Map<String, Object?>>();

List<Map<String, Object?>> _pasos(Map<String, Object?> escenario) =>
    (escenario['steps'] as List? ?? const []).cast<Map<String, Object?>>();

String _estado(Map<String, Object?> paso) =>
    (paso['result'] as Map?)?['status'] as String? ?? 'undefined';

int _duracion(Map<String, Object?> paso) =>
    ((paso['result'] as Map?)?['duration'] as num?)?.toInt() ?? 0;

String? _error(Map<String, Object?> paso) =>
    (paso['result'] as Map?)?['error_message'] as String?;

// -- HTML --------------------------------------------------------------------

String _html(List<Map<String, Object?>> features, _Resumen resumen) {
  final b = StringBuffer();

  b.writeln('<!DOCTYPE html>');
  b.writeln('<html lang="es">');
  b.writeln('<head>');
  b.writeln('<meta charset="utf-8">');
  b.writeln(
    '<meta name="viewport" content="width=device-width, '
    'initial-scale=1">',
  );
  b.writeln('<title>Pruebas BDD de AdoPet</title>');
  b.writeln('<link rel="stylesheet" href="estilo.css">');
  b.writeln('</head>');
  b.writeln('<body>');

  b.writeln('<h1>Pruebas BDD de AdoPet</h1>');
  b.writeln(
    '<p class="sub">Escenarios de Gherkin generados desde '
    '<code>test/bdd/*.feature</code> y ejecutados con '
    '<code>flutter test</code>.</p>',
  );

  // Resumen
  b.writeln('<div class="resumen ${resumen.todoEnVerde ? "ok" : "mal"}">');
  b.write(_tarjeta('Features', '${resumen.features}'));
  b.write(_tarjeta('Escenarios', '${resumen.escenarios}'));
  b.write(_tarjeta('En verde', '${resumen.escenariosOk}', clase: 'passed'));
  b.write(
    _tarjeta(
      'En rojo',
      '${resumen.escenariosFallidos}',
      clase: resumen.escenariosFallidos > 0 ? 'failed' : null,
    ),
  );
  b.write(_tarjeta('Pasos', '${resumen.pasos}'));
  b.write(_tarjeta('Duración', '${resumen.segundos} s'));
  b.writeln('</div>');

  for (final feature in features) {
    final escenarios = _elementos(feature);
    final fallidos = escenarios
        .where((e) => _pasos(e).any((p) => _estado(p) == 'failed'))
        .length;

    b.writeln('<section class="feature">');
    b.writeln(
      '<h2>${_esc(feature['keyword'] as String? ?? 'Feature')}: '
      '${_esc(feature['name'] as String? ?? '')}</h2>',
    );
    b.writeln(
      '<p class="ruta"><code>${_esc(feature['uri'] as String? ?? '')}'
      '</code> · ${escenarios.length} escenarios'
      '${fallidos > 0 ? ", <strong class=\"failed\">$fallidos en rojo"
                "</strong>" : ""}</p>',
    );

    final etiquetas = (feature['tags'] as List? ?? const [])
        .cast<Map<String, Object?>>()
        .map((t) => t['name'] as String? ?? '')
        .where((t) => t.isNotEmpty);
    if (etiquetas.isNotEmpty) {
      b.writeln(
        '<p class="etiquetas">'
        '${etiquetas.map((t) => '<span>${_esc(t)}</span>').join(' ')}</p>',
      );
    }

    final descripcion = (feature['description'] as String? ?? '').trim();
    if (descripcion.isNotEmpty) {
      b.writeln('<p class="descripcion">${_esc(descripcion)}</p>');
    }

    for (final escenario in escenarios) {
      b.write(_escenarioHtml(escenario));
    }

    b.writeln('</section>');
  }

  b.writeln('</body>');
  b.writeln('</html>');
  return b.toString();
}

String _escenarioHtml(Map<String, Object?> escenario) {
  final pasos = _pasos(escenario);
  final falla = pasos.any((p) => _estado(p) == 'failed');
  final nanos = pasos.fold<int>(0, (suma, p) => suma + _duracion(p));

  final b = StringBuffer();
  // Los escenarios en rojo vienen abiertos: es lo que se va a leer.
  b.writeln(
    '<details class="escenario ${falla ? "failed" : "passed"}"'
    '${falla ? " open" : ""}>',
  );
  b.writeln(
    '<summary>'
    '<span class="marca">${falla ? "✗" : "✓"}</span>'
    '<span class="nombre">${_esc(escenario['name'] as String? ?? '')}</span>'
    '<span class="tiempo">${(nanos / 1000000).round()} ms</span>'
    '</summary>',
  );

  final descripcion = (escenario['description'] as String? ?? '').trim();
  if (descripcion.isNotEmpty) {
    b.writeln('<p class="descripcion">${_esc(descripcion)}</p>');
  }

  b.writeln('<ol class="pasos">');
  for (final paso in pasos) {
    final estado = _estado(paso);
    b.writeln('<li class="$estado">');
    b.writeln(
      '<span class="clave">'
      '${_esc((paso['keyword'] as String? ?? '').trim())}</span> '
      '${_esc(paso['name'] as String? ?? '')}',
    );

    final filas = (paso['rows'] as List? ?? const [])
        .cast<Map<String, Object?>>();
    if (filas.isNotEmpty) {
      b.writeln('<table>');
      for (final (i, fila) in filas.indexed) {
        final celdas = (fila['cells'] as List? ?? const []).cast<String>();
        final etiqueta = i == 0 ? 'th' : 'td';
        b.writeln(
          '<tr>${celdas.map((c) => '<$etiqueta>${_esc(c)}'
              '</$etiqueta>').join()}</tr>',
        );
      }
      b.writeln('</table>');
    }

    final error = _error(paso);
    if (error != null && error.trim().isNotEmpty) {
      b.writeln('<pre class="error">${_esc(error.trim())}</pre>');
    }
    b.writeln('</li>');
  }
  b.writeln('</ol>');
  b.writeln('</details>');
  return b.toString();
}

String _tarjeta(String titulo, String valor, {String? clase}) =>
    '<div class="tarjeta"><span class="titulo">${_esc(titulo)}</span>'
    '<span class="valor ${clase ?? ''}">${_esc(valor)}</span></div>';

String _esc(String texto) => const HtmlEscape().convert(texto);

const _css = '''
/* Reporte BDD de AdoPet. Sin fuentes ni scripts externos: Jenkins sirve los
   archivos del workspace con Content-Security-Policy y los bloquearía. */

:root {
  --fondo: #f6f7f9;
  --panel: #ffffff;
  --borde: #dcdfe4;
  --texto: #1f2328;
  --suave: #5b6672;
  --verde: #1a7f37;
  --rojo: #cf222e;
  --gris: #8c959f;
}

* { box-sizing: border-box; }

body {
  margin: 0 auto;
  padding: 24px 16px 64px;
  max-width: 980px;
  background: var(--fondo);
  color: var(--texto);
  font: 15px/1.5 "Segoe UI", system-ui, -apple-system, Arial, sans-serif;
}

h1 { margin: 0 0 4px; font-size: 24px; }
h2 { margin: 0 0 6px; font-size: 18px; }

.sub, .ruta, .descripcion { color: var(--suave); }
.sub { margin: 0 0 24px; }
.ruta { margin: 0 0 10px; font-size: 13px; }
.descripcion { margin: 8px 0 12px; white-space: pre-line; font-size: 14px; }

code {
  font-family: Consolas, "Courier New", monospace;
  font-size: 0.92em;
}

/* Resumen */
.resumen {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin: 0 0 28px;
  padding: 14px;
  background: var(--panel);
  border: 1px solid var(--borde);
  border-left: 5px solid var(--verde);
  border-radius: 8px;
}
.resumen.mal { border-left-color: var(--rojo); }

.tarjeta { flex: 1 1 110px; }
.tarjeta .titulo {
  display: block;
  font-size: 12px;
  text-transform: uppercase;
  letter-spacing: 0.04em;
  color: var(--suave);
}
.tarjeta .valor { display: block; font-size: 22px; font-weight: 600; }
.valor.passed { color: var(--verde); }
.valor.failed { color: var(--rojo); }

/* Features */
.feature {
  margin: 0 0 20px;
  padding: 16px;
  background: var(--panel);
  border: 1px solid var(--borde);
  border-radius: 8px;
}

.etiquetas { margin: 0 0 10px; }
.etiquetas span {
  display: inline-block;
  padding: 1px 8px;
  border-radius: 10px;
  background: #eaeef2;
  color: var(--suave);
  font-size: 12px;
}

/* Escenarios */
.escenario {
  margin: 8px 0;
  border: 1px solid var(--borde);
  border-left: 4px solid var(--gris);
  border-radius: 6px;
  background: var(--fondo);
}
.escenario.passed { border-left-color: var(--verde); }
.escenario.failed { border-left-color: var(--rojo); }

summary {
  display: flex;
  align-items: baseline;
  gap: 8px;
  padding: 8px 12px;
  cursor: pointer;
  font-weight: 600;
}
summary::-webkit-details-marker { display: none; }

.marca { font-weight: 700; }
.escenario.passed .marca { color: var(--verde); }
.escenario.failed .marca { color: var(--rojo); }
.nombre { flex: 1; }
.tiempo { font-weight: 400; font-size: 12px; color: var(--suave); }

.escenario > .descripcion { padding: 0 12px; }

/* Pasos */
ol.pasos {
  margin: 0;
  padding: 0 12px 12px 36px;
  list-style: decimal;
}
ol.pasos li { padding: 3px 0; color: var(--texto); }
ol.pasos li.skipped { color: var(--gris); }
ol.pasos li.failed { color: var(--rojo); }
ol.pasos li.undefined { color: #9a6700; }

.clave { font-weight: 600; }

ol.pasos table {
  margin: 6px 0;
  border-collapse: collapse;
  font-size: 13px;
}
ol.pasos th, ol.pasos td {
  padding: 3px 10px;
  border: 1px solid var(--borde);
  text-align: left;
}
ol.pasos th { background: #eaeef2; }

pre.error {
  margin: 8px 0 4px;
  padding: 10px;
  overflow-x: auto;
  background: #fff5f5;
  border: 1px solid #ffc1c0;
  border-radius: 6px;
  color: var(--texto);
  font-family: Consolas, "Courier New", monospace;
  font-size: 12px;
  white-space: pre-wrap;
}
''';
