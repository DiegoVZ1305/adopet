import 'package:adoptapet/data/models/pet.dart';
import 'package:bdd_widget_test/data_table.dart' as bdd;
import 'package:flutter_test/flutter_test.dart';

import '_mundo.dart';

/// Usage: el catálogo de mascotas disponibles
///
/// La tabla del escenario es el catálogo entero: así la feature se lee como
/// la especificación de la búsqueda y no hace falta mirar el Dart para saber
/// con qué datos se comparó.
///
/// Las celdas llegan con el tipo con que están escritas: entrecomilladas son
/// `String` y los números desnudos, `num`. De ahí el `as num` en los meses.
Future<void> elCatalogoDeMascotasDisponibles(
  WidgetTester tester,
  bdd.DataTable dataTable,
) async {
  Mundo.catalogo = [
    for (final (indice, fila) in dataTable.asMaps().indexed)
      Pet(
        id: 'mascota-${indice + 1}',
        name: fila['nombre']!,
        species: fila['especie']!,
        gender: fila['sexo'],
        ageMonths: (fila['meses'] as num).toInt(),
        description: fila['ficha'],
      ),
  ];
}
