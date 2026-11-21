# language: es
@bdd
Característica: Búsqueda por descripción sin IA

  Cuando no hay clave de Gemini —o la API falla— la búsqueda por descripción
  responde con una coincidencia local por palabras clave y avisa en pantalla
  de que no se usó IA. Pedir perro y recibir gatos no es una coincidencia
  aproximada: la especie y el sexo descartan, no puntúan.

  Antecedentes:
    Dado el catálogo de mascotas disponibles
      | 'nombre' | 'especie' | 'sexo'   | 'meses' | 'ficha'                                        |
      | 'Luna'   | 'dog'     | 'female' | 8       | 'Cachorra tranquila, ideal para departamento.'  |
      | 'Simba'  | 'cat'     | 'male'   | 48      | 'Gato adulto independiente.'                    |
      | 'Rocky'  | 'dog'     | 'male'   | 60      | 'Necesita jardín y mucho ejercicio.'            |

  Escenario: Pedir un perro no devuelve gatos
    Cuando busco mascotas con {'un perro tranquilo para departamento'}
    Entonces la búsqueda responde sin IA
    Y la búsqueda avisa de que la IA no está configurada
    Y la primera sugerencia es {'Luna'}
    Y entre las sugerencias no aparece {'Simba'}

  Escenario: Pedir una hembra descarta a los machos
    Cuando busco mascotas con {'una hembra'}
    Entonces hay {1} sugerencias
    Y la primera sugerencia es {'Luna'}

  Escenario: La ficha de la mascota también cuenta
    Cuando busco mascotas con {'un perro con jardín y ejercicio'}
    Entonces la primera sugerencia es {'Rocky'}

  Escenario: Si nada encaja se dice con claridad
    Cuando busco mascotas con {'un conejo'}
    Entonces no hay sugerencias
    Y el resumen es {'No se encontraron mascotas que coincidan con esa descripción.'}
