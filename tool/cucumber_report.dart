// Convierte el reporte JSON de `flutter test` en Cucumber JSON.
//
// Jenkins muestra los resultados de Cucumber con el plugin cucumber-reports,
// que espera el JSON que generan los runners de Cucumber: un array de
// features, cada una con sus escenarios y cada escenario con sus pasos.
//
// bdd_widget_test no produce ese formato: traduce Gherkin a widget tests, y lo
// que sale de `flutter test --file-reporter json` son tests sueltos. Este
// script junta las dos mitades --los `*.feature` para la estructura y el
// reporte de `flutter test` para los resultados-- y escribe el JSON que el
// plugin sabe leer.
//
// Uso:
//   dart run tool/cucumber_report.dart \
//       build/reports/bdd-report.json test/bdd build/reports/cucumber.json
//
// Lo que es exacto y lo que es aproximado:
//
//   * Exacto: qué features y escenarios existen, sus etiquetas, sus líneas,
//     el texto de cada paso, y si cada escenario pasó o falló.
//   * Aproximado: el reparto del tiempo entre los pasos de un escenario.
//     `flutter test` cronometra el test completo, no paso a paso, así que la
//     duración del escenario se divide entre sus pasos. El total por escenario
//     y por feature sí es el real.
//   * Deducido: cuál de los pasos falló. Se busca en la traza del error el
//     primer archivo de `bdd_steps/` que aparezca; ese paso queda en `failed`,
//     los anteriores en `passed` y los siguientes en `skipped`. Si la traza no
//     nombra ningún paso (por ejemplo si falla el propio armado del test), el
//     fallo se atribuye al primer paso.

import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln(
      'Uso: dart run tool/cucumber_report.dart '
      '<reporte-de-flutter-test.json> <directorio-de-features> <salida.json>',
    );
    exit(64); // EX_USAGE
  }

  final entrada = File(args[0]);
  final directorioFeatures = Directory(args[1]);
  final salida = File(args[2]);

  if (!entrada.existsSync()) {
    stderr.writeln('No existe el reporte de pruebas: ${entrada.path}');
    exit(66); // EX_NOINPUT
  }
  if (!directorioFeatures.existsSync()) {
    stderr.writeln(
      'No existe el directorio de features: ${directorioFeatures.path}',
    );
    exit(66);
  }

  final ejecucion = _Ejecucion.desdeReporte(entrada);

  final features =
      directorioFeatures
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.feature'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  if (features.isEmpty) {
    stderr.writeln(
      'No se encontró ningún *.feature en ${directorioFeatures.path}',
    );
    exit(66);
  }

  final avisos = <String>[];
  final json = <Map<String, Object?>>[];

  for (final archivo in features) {
    final feature = _Parser(archivo).parse();
    json.add(_aCucumber(feature, ejecucion, avisos));
  }

  salida.parent.createSync(recursive: true);
  salida.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(json));

  final escenarios = json
      .expand((f) => (f['elements'] as List).cast<Map<String, Object?>>())
      .toList();
  final fallidos = escenarios
      .where(
        (e) => (e['steps'] as List).cast<Map<String, Object?>>().any(
          (p) => (p['result'] as Map)['status'] == 'failed',
        ),
      )
      .length;

  stdout.writeln('Cucumber JSON: ${salida.path}');
  stdout.writeln(
    '  ${json.length} features, ${escenarios.length} escenarios, '
    '$fallidos con fallos.',
  );
  for (final aviso in avisos) {
    stdout.writeln('  AVISO: $aviso');
  }
}

// -- Resultados de flutter test ----------------------------------------------

class _Resultado {
  _Resultado(this.estado, this.duracionMs, this.mensaje, this.traza);

  /// `passed`, `failed` o `skipped`.
  final String estado;
  final int duracionMs;

  /// Lo que se le muestra a quien lea el reporte: el error y, si lo hay, el
  /// volcado de `flutter_test` con el valor esperado y el obtenido.
  final String? mensaje;

  /// El texto donde buscar qué paso falló.
  final String? traza;
}

/// Los resultados de `flutter test --file-reporter json`, indexados por el
/// archivo de prueba y el nombre del escenario.
class _Ejecucion {
  _Ejecucion(this._porArchivoYEscenario);

  final Map<String, Map<String, _Resultado>> _porArchivoYEscenario;

  _Resultado? resultado(String archivoDePrueba, String escenario) {
    for (final entrada in _porArchivoYEscenario.entries) {
      if (entrada.key.endsWith(archivoDePrueba)) {
        final resultado = entrada.value[escenario];
        if (resultado != null) return resultado;
      }
    }
    return null;
  }

  static _Ejecucion desdeReporte(File reporte) {
    final suites = <int, String>{}; // id de suite -> ruta normalizada
    final grupos = <int, String>{}; // id de grupo -> nombre completo
    final pruebas = <int, _PruebaEnCurso>{};
    final resultados = <String, Map<String, _Resultado>>{};

    for (final linea in reporte.readAsLinesSync()) {
      final texto = linea.trim();
      if (!texto.startsWith('{')) continue;

      final Map<String, Object?> evento;
      try {
        evento = jsonDecode(texto) as Map<String, Object?>;
      } catch (_) {
        // El reporter mezcla alguna línea suelta cuando el proceso muere.
        continue;
      }

      switch (evento['type']) {
        case 'suite':
          final suite = evento['suite'] as Map<String, Object?>;
          suites[suite['id'] as int] = _normalizar(
            suite['path'] as String? ?? '',
          );

        case 'group':
          final grupo = evento['group'] as Map<String, Object?>;
          grupos[grupo['id'] as int] = grupo['name'] as String? ?? '';

        case 'testStart':
          final prueba = evento['test'] as Map<String, Object?>;
          final idsDeGrupo = (prueba['groupIDs'] as List? ?? const [])
              .cast<int>();
          pruebas[prueba['id'] as int] = _PruebaEnCurso(
            archivo: suites[prueba['suiteID'] as int] ?? '',
            nombreCompleto: prueba['name'] as String? ?? '',
            grupoMasProfundo: idsDeGrupo.isEmpty
                ? ''
                : grupos[idsDeGrupo.last] ?? '',
            inicioMs: evento['time'] as int? ?? 0,
          );

        case 'error':
          final prueba = pruebas[evento['testID'] as int];
          if (prueba == null) continue;
          // Un test puede emitir varios errores; el primero es el que cuenta.
          prueba.error ??= evento['error'] as String?;
          prueba.traza ??= evento['stackTrace'] as String?;

        case 'print':
          // Cuando falla un testWidgets, el evento `error` solo trae
          // «Test failed. See exception logs above.» con la traza vacía: el
          // volcado de verdad —con el valor esperado, el obtenido y la pila
          // que nombra el paso— sale por aquí.
          final prueba = pruebas[evento['testID'] as int];
          if (prueba == null) continue;
          final mensaje = evento['message'] as String?;
          if (mensaje != null) prueba.salida.add(mensaje);

        case 'testDone':
          final prueba = pruebas[evento['testID'] as int];
          if (prueba == null) continue;
          if (evento['hidden'] == true) continue; // setUpAll / tearDownAll

          final escenario = prueba.nombreDelEscenario;
          if (escenario.isEmpty) continue;

          final skipped = evento['skipped'] == true;
          final volcado = prueba.salida.join('\n').trim();
          resultados.putIfAbsent(
            prueba.archivo,
            () => {},
          )[escenario] = _Resultado(
            skipped
                ? 'skipped'
                : evento['result'] == 'success'
                ? 'passed'
                : 'failed',
            ((evento['time'] as int? ?? 0) - prueba.inicioMs).clamp(0, 1 << 40),
            [
              if ((prueba.error ?? '').isNotEmpty) prueba.error!,
              if ((prueba.traza ?? '').isNotEmpty) prueba.traza!,
              if (volcado.isNotEmpty) volcado,
            ].join('\n\n'),
            [prueba.traza ?? '', volcado].join('\n'),
          );
      }
    }

    return _Ejecucion(resultados);
  }
}

class _PruebaEnCurso {
  _PruebaEnCurso({
    required this.archivo,
    required this.nombreCompleto,
    required this.grupoMasProfundo,
    required this.inicioMs,
  });

  final String archivo;

  /// package:test concatena los nombres de los grupos y del test.
  final String nombreCompleto;

  /// Nombre completo del grupo más interno, que también lleva sus ancestros.
  final String grupoMasProfundo;
  final int inicioMs;
  String? error;
  String? traza;

  /// Lo que el test escribió por consola, incluido el volcado de un fallo.
  final List<String> salida = [];

  /// El nombre del escenario, sin los nombres de la feature ni de la regla.
  String get nombreDelEscenario {
    if (grupoMasProfundo.isEmpty) return nombreCompleto;
    final prefijo = '$grupoMasProfundo ';
    return nombreCompleto.startsWith(prefijo)
        ? nombreCompleto.substring(prefijo.length)
        : nombreCompleto;
  }
}

String _normalizar(String ruta) => ruta.replaceAll('\\', '/');

// -- Gherkin -----------------------------------------------------------------

class _Etiqueta {
  _Etiqueta(this.nombre, this.linea);
  final String nombre;
  final int linea;
}

class _Paso {
  _Paso(
    this.palabraClave,
    this.texto,
    this.linea,
    this.tabla, {
    String? plantilla,
  }) : _plantilla = plantilla ?? texto;

  final String palabraClave;

  /// El texto que se muestra, ya con los placeholders del esquema sustituidos.
  final String texto;
  final int linea;
  final List<List<String>> tabla;

  /// El texto tal como está escrito en la feature, con sus `<placeholders>`.
  ///
  /// De este sale el nombre del archivo de pasos: el generador lo calcula
  /// sobre la plantilla, no sobre cada fila de la tabla de ejemplos, así que
  /// las tres filas de un esquema comparten una sola implementación.
  final String _plantilla;

  _Paso conTexto(String nuevo) =>
      _Paso(palabraClave, nuevo, linea, tabla, plantilla: _plantilla);

  /// El archivo de pasos que bdd_widget_test genera para este paso.
  ///
  /// Mismo criterio que el generador: fuera los parámetros, los acentos a
  /// ASCII y las palabras unidas con guión bajo. Sirve para dos cosas: enlazar
  /// el paso con su implementación en el reporte y, cuando el escenario falla,
  /// reconocer en la traza qué paso la provocó.
  String get archivoDePasos {
    final sinParametros = _plantilla
        .replaceAll(RegExp(r'\{[^}]*\}'), ' ')
        .replaceAll(RegExp('<[^>]*>'), ' ');
    final palabras = _aAscii(
      sinParametros,
    ).split(RegExp('[^a-z0-9]+')).where((p) => p.isNotEmpty).toList();
    return '${palabras.join('_')}.dart';
  }
}

class _Escenario {
  _Escenario({
    required this.palabraClave,
    required this.nombre,
    required this.descripcion,
    required this.linea,
    required this.etiquetas,
    required this.pasos,
  });

  final String palabraClave;
  final String nombre;
  final String descripcion;
  final int linea;
  final List<_Etiqueta> etiquetas;
  final List<_Paso> pasos;
}

class _Feature {
  _Feature({
    required this.archivo,
    required this.palabraClave,
    required this.nombre,
    required this.descripcion,
    required this.linea,
    required this.etiquetas,
    required this.escenarios,
  });

  final String archivo;
  final String palabraClave;
  final String nombre;
  final String descripcion;
  final int linea;
  final List<_Etiqueta> etiquetas;
  final List<_Escenario> escenarios;

  /// El `*_test.dart` que build_runner genera a partir de esta feature.
  String get archivoDePrueba =>
      archivo.replaceAll(RegExp(r'\.feature$'), '_test.dart');
}

/// Palabras clave de Gherkin, por dialecto.
///
/// Solo los dos dialectos que usa este proyecto. Añadir otro es añadir una
/// entrada: el parser no tiene nada específico del español.
const _dialectos = <String, Map<String, List<String>>>{
  'en': {
    'feature': ['Feature'],
    'background': ['Background'],
    'rule': ['Rule'],
    'scenario': ['Scenario', 'Example'],
    'outline': ['Scenario Outline', 'Scenario Template'],
    'examples': ['Examples', 'Scenarios'],
    'step': ['Given', 'When', 'Then', 'And', 'But'],
  },
  'es': {
    'feature': ['Característica', 'Necesidad del negocio', 'Requisito'],
    'background': ['Antecedentes'],
    'rule': ['Regla'],
    'scenario': ['Escenario', 'Ejemplo'],
    'outline': ['Esquema del escenario'],
    'examples': ['Ejemplos'],
    'step': [
      'Dado',
      'Dada',
      'Dados',
      'Dadas',
      'Cuando',
      'Entonces',
      'Pero',
      'Y',
      'E',
    ],
  },
};

class _Parser {
  _Parser(this._archivo);

  final File _archivo;
  late Map<String, List<String>> _dialecto;

  _Feature parse() {
    final lineas = _archivo.readAsLinesSync();
    final ruta = _normalizar(_archivo.path);

    _dialecto = _dialectos[_idiomaDeclarado(lineas)] ?? _dialectos['en']!;

    String? nombreFeature;
    var lineaFeature = 0;
    var palabraFeature = 'Feature';
    final descripcionFeature = <String>[];
    var etiquetasFeature = <_Etiqueta>[];

    final escenarios = <_Escenario>[];

    // Antecedentes de la feature y de la regla en curso. bdd_widget_test los
    // ejecuta dentro de cada test, así que en el reporte van como los primeros
    // pasos de cada escenario.
    var antecedentesFeature = <_Paso>[];
    var antecedentesRegla = <_Paso>[];
    var dentroDeRegla = false;

    var etiquetasPendientes = <_Etiqueta>[];
    var etiquetasRegla = <_Etiqueta>[];

    // Bloque abierto: 'feature', 'background', 'rule', 'scenario', 'outline'.
    var bloque = '';
    var pasosEnCurso = <_Paso>[];
    var descripcionEnCurso = <String>[];
    var nombreEnCurso = '';
    var palabraEnCurso = '';
    var lineaEnCurso = 0;
    var etiquetasEnCurso = <_Etiqueta>[];
    var tablaEjemplos = <List<String>>[];
    var enEjemplos = false;

    void cerrarBloque() {
      switch (bloque) {
        case 'background':
          if (dentroDeRegla) {
            antecedentesRegla = pasosEnCurso;
          } else {
            antecedentesFeature = pasosEnCurso;
          }

        case 'scenario':
          escenarios.add(
            _Escenario(
              palabraClave: palabraEnCurso,
              nombre: nombreEnCurso,
              descripcion: descripcionEnCurso.join('\n').trim(),
              linea: lineaEnCurso,
              etiquetas: [
                ...etiquetasFeature,
                ...etiquetasRegla,
                ...etiquetasEnCurso,
              ],
              pasos: [
                ...antecedentesFeature,
                ...antecedentesRegla,
                ...pasosEnCurso,
              ],
            ),
          );

        case 'outline':
          escenarios.addAll(
            _expandir(
              palabraClave: palabraEnCurso,
              nombre: nombreEnCurso,
              descripcion: descripcionEnCurso.join('\n').trim(),
              linea: lineaEnCurso,
              etiquetas: [
                ...etiquetasFeature,
                ...etiquetasRegla,
                ...etiquetasEnCurso,
              ],
              antecedentes: [...antecedentesFeature, ...antecedentesRegla],
              plantilla: pasosEnCurso,
              ejemplos: tablaEjemplos,
            ),
          );
      }
      bloque = '';
      pasosEnCurso = [];
      descripcionEnCurso = [];
      etiquetasEnCurso = [];
      tablaEjemplos = [];
      enEjemplos = false;
    }

    for (var i = 0; i < lineas.length; i++) {
      final numero = i + 1;
      final linea = lineas[i].trim();

      if (linea.isEmpty) continue;
      if (linea.startsWith('#')) continue;

      if (linea.startsWith('@')) {
        etiquetasPendientes.addAll(
          linea
              .split(RegExp(r'\s+'))
              .where((t) => t.startsWith('@'))
              .map((t) => _Etiqueta(t, numero)),
        );
        continue;
      }

      if (linea.startsWith('|')) {
        final fila = _celdas(linea);
        if (enEjemplos) {
          tablaEjemplos.add(fila);
        } else if (pasosEnCurso.isNotEmpty) {
          pasosEnCurso.last.tabla.add(fila);
        }
        continue;
      }

      final palabra = _palabraClaveDe(linea);
      if (palabra != null) {
        final (tipo, clave, resto) = palabra;

        if (tipo == 'examples') {
          enEjemplos = true;
          continue;
        }

        cerrarBloque();

        switch (tipo) {
          case 'feature':
            nombreFeature = resto;
            palabraFeature = clave;
            lineaFeature = numero;
            etiquetasFeature = etiquetasPendientes;
            bloque = 'feature';

          case 'rule':
            // Una regla abre su propio ámbito: etiquetas y antecedentes
            // propios, que se suman a los de la feature.
            dentroDeRegla = true;
            etiquetasRegla = etiquetasPendientes;
            antecedentesRegla = [];
            bloque = 'rule';

          case 'background':
            bloque = 'background';

          case 'scenario':
          case 'outline':
            bloque = tipo;
            palabraEnCurso = clave;
            nombreEnCurso = resto;
            lineaEnCurso = numero;
            etiquetasEnCurso = etiquetasPendientes;
        }

        etiquetasPendientes = [];
        continue;
      }

      // Las palabras de paso solo cuentan dentro de un bloque que admite
      // pasos. Gherkin lee todo lo que va entre una `Característica:` (o una
      // `Regla:`) y su primer bloque como descripción, así que una frase que
      // empieza por «Cuando» ahí es prosa, no un paso suelto.
      const admitenPasos = ['background', 'scenario', 'outline'];
      if (admitenPasos.contains(bloque)) {
        final paso = _pasoDe(linea, numero);
        if (paso != null) {
          pasosEnCurso.add(paso);
          continue;
        }
      }

      // No es etiqueta, ni palabra clave, ni paso, ni tabla: descripción.
      if (bloque == 'feature') {
        descripcionFeature.add(linea);
      } else if (bloque == 'scenario' || bloque == 'outline') {
        descripcionEnCurso.add(linea);
      }
    }
    cerrarBloque();

    if (nombreFeature == null) {
      throw FormatException('${_archivo.path} no declara ninguna feature.');
    }

    return _Feature(
      archivo: ruta,
      palabraClave: palabraFeature,
      nombre: nombreFeature,
      descripcion: descripcionFeature.join('\n').trim(),
      linea: lineaFeature,
      etiquetas: etiquetasFeature,
      escenarios: escenarios,
    );
  }

  String _idiomaDeclarado(List<String> lineas) {
    for (final linea in lineas) {
      final texto = linea.trim();
      if (texto.isEmpty) continue;
      if (!texto.startsWith('#')) break; // el header va antes de la feature
      final match = RegExp(
        r'^#\s*language\s*:\s*([A-Za-z-]+)',
      ).firstMatch(texto);
      if (match != null) return match.group(1)!.toLowerCase();
    }
    return 'en';
  }

  /// `(tipo, palabra clave, resto de la línea)` si la línea abre un bloque.
  (String, String, String)? _palabraClaveDe(String linea) {
    // De más larga a más corta: "Esquema del escenario" antes de "Escenario".
    const orden = [
      'outline',
      'examples',
      'feature',
      'background',
      'rule',
      'scenario',
    ];
    for (final tipo in orden) {
      for (final clave in _dialecto[tipo]!) {
        if (linea.toLowerCase().startsWith('${clave.toLowerCase()}:')) {
          return (tipo, clave, linea.substring(clave.length + 1).trim());
        }
      }
    }
    return null;
  }

  _Paso? _pasoDe(String linea, int numero) {
    if (linea.startsWith('* ')) {
      return _Paso('* ', linea.substring(2).trim(), numero, []);
    }
    for (final clave in _dialecto['step']!) {
      if (linea.startsWith('$clave ')) {
        return _Paso(
          '$clave ',
          linea.substring(clave.length + 1).trim(),
          numero,
          [],
        );
      }
    }
    return null;
  }

  static List<String> _celdas(String linea) {
    final partes = linea.split('|');
    // El split deja un hueco vacío antes del primer | y después del último.
    return partes.sublist(1, partes.length - 1).map((c) => c.trim()).toList();
  }

  /// Un escenario por fila de la tabla de ejemplos.
  ///
  /// El nombre tiene que coincidir con el que genera bdd_widget_test, que es
  /// el del esquema más las celdas entre paréntesis: así se puede emparejar
  /// con el resultado que dio `flutter test`.
  static List<_Escenario> _expandir({
    required String palabraClave,
    required String nombre,
    required String descripcion,
    required int linea,
    required List<_Etiqueta> etiquetas,
    required List<_Paso> antecedentes,
    required List<_Paso> plantilla,
    required List<List<String>> ejemplos,
  }) {
    if (ejemplos.length < 2) return const [];

    final cabeceras = ejemplos.first;
    return [
      for (final fila in ejemplos.skip(1))
        _Escenario(
          palabraClave: palabraClave,
          nombre: '$nombre (${fila.join(', ')})',
          descripcion: descripcion,
          linea: linea,
          etiquetas: etiquetas,
          pasos: [
            ...antecedentes,
            for (final paso in plantilla)
              paso.conTexto(_sustituir(paso.texto, cabeceras, fila)),
          ],
        ),
    ];
  }

  static String _sustituir(
    String texto,
    List<String> cabeceras,
    List<String> fila,
  ) {
    var resultado = texto;
    for (var i = 0; i < cabeceras.length && i < fila.length; i++) {
      resultado = resultado.replaceAll('<${cabeceras[i]}>', fila[i]);
    }
    return resultado;
  }
}

// -- Cucumber JSON -----------------------------------------------------------

Map<String, Object?> _aCucumber(
  _Feature feature,
  _Ejecucion ejecucion,
  List<String> avisos,
) {
  final idFeature = _slug(feature.nombre);

  return {
    'uri': feature.archivo,
    'id': idFeature,
    'keyword': feature.palabraClave,
    'name': feature.nombre,
    'description': feature.descripcion,
    'line': feature.linea,
    if (feature.etiquetas.isNotEmpty)
      'tags': [
        for (final e in feature.etiquetas) {'name': e.nombre, 'line': e.linea},
      ],
    'elements': [
      for (final escenario in feature.escenarios)
        _escenarioACucumber(feature, idFeature, escenario, ejecucion, avisos),
    ],
  };
}

Map<String, Object?> _escenarioACucumber(
  _Feature feature,
  String idFeature,
  _Escenario escenario,
  _Ejecucion ejecucion,
  List<String> avisos,
) {
  final resultado = ejecucion.resultado(
    feature.archivoDePrueba,
    escenario.nombre,
  );

  if (resultado == null) {
    avisos.add(
      'sin resultado para «${escenario.nombre}» '
      '(${feature.archivoDePrueba}); se marca como no ejecutado.',
    );
  }

  final estado = resultado?.estado ?? 'skipped';
  final pasos = escenario.pasos;

  // El cronómetro es por test, no por paso: se reparte a partes iguales para
  // que el total del escenario cuadre con lo que midió flutter test.
  final nanosTotales = (resultado?.duracionMs ?? 0) * 1000000;
  final porPaso = pasos.isEmpty ? 0 : nanosTotales ~/ pasos.length;
  final resto = pasos.isEmpty ? 0 : nanosTotales - porPaso * pasos.length;

  final indiceDelFallo = estado == 'failed'
      ? _pasoQueFallo(pasos, resultado?.traza)
      : -1;

  return {
    'id': '$idFeature;${_slug(escenario.nombre)}',
    'keyword': escenario.palabraClave,
    'name': escenario.nombre,
    'description': escenario.descripcion,
    'line': escenario.linea,
    'type': 'scenario',
    if (escenario.etiquetas.isNotEmpty)
      'tags': [
        for (final e in escenario.etiquetas)
          {'name': e.nombre, 'line': e.linea},
      ],
    'steps': [
      for (final (i, paso) in pasos.indexed)
        {
          'keyword': paso.palabraClave,
          'name': paso.texto,
          'line': paso.linea,
          'match': {'location': 'test/bdd_steps/${paso.archivoDePasos}'},
          if (paso.tabla.isNotEmpty)
            'rows': [
              for (final fila in paso.tabla) {'cells': fila},
            ],
          'result': {
            'status': switch (estado) {
              'passed' => 'passed',
              'skipped' => 'skipped',
              _ when i < indiceDelFallo => 'passed',
              _ when i == indiceDelFallo => 'failed',
              _ => 'skipped',
            },
            'duration': porPaso + (i == pasos.length - 1 ? resto : 0),
            if (estado == 'failed' && i == indiceDelFallo)
              'error_message': (resultado?.mensaje ?? '').isEmpty
                  ? 'El escenario falló sin mensaje.'
                  : resultado!.mensaje!,
          },
        },
    ],
  };
}

/// El índice del paso al que apunta la traza del error, o 0 si no hay pista.
///
/// La traza nombra los marcos del más reciente al más antiguo, así que el
/// primer archivo de pasos que aparece es el paso que estaba corriendo.
int _pasoQueFallo(List<_Paso> pasos, String? traza) {
  if (traza == null || traza.isEmpty) return 0;
  for (final linea in traza.split('\n')) {
    final plana = _normalizar(linea);
    for (final (i, paso) in pasos.indexed) {
      if (plana.contains('bdd_steps/${paso.archivoDePasos}')) return i;
    }
  }
  return 0;
}

/// Identificador estable y legible, como los que generan los runners de
/// Cucumber: minúsculas, sin acentos y con guiones.
String _slug(String texto) => _aAscii(
  texto,
).split(RegExp('[^a-z0-9]+')).where((p) => p.isNotEmpty).join('-');

/// Minúsculas y acentos doblados sobre ASCII, igual que hace el generador.
String _aAscii(String texto) {
  const acentos = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
  var plano = texto.toLowerCase();
  acentos.forEach((de, a) => plano = plano.replaceAll(de, a));
  return plano;
}
