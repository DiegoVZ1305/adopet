# language: es
@bdd
Característica: Filtro de mascotas

  Quien busca mascota acota el catálogo por especie, sexo y tramo de edad.
  El contador de filtros activos alimenta la insignia de la pantalla de
  búsqueda, y el tramo de edad se traduce a meses porque es lo que entiende
  la consulta de Supabase.

  Antecedentes:
    Dado un filtro de mascotas vacío

  Escenario: Un filtro recién abierto no acota nada
    Entonces el filtro está vacío
    Y el filtro tiene {0} criterios activos
    Y el filtro no acota la edad

  Escenario: Cada criterio elegido suma al contador
    Cuando elijo la especie {'dog'}
    Y elijo el sexo {'female'}
    Y elijo el tramo de edad {'joven'}
    Entonces el filtro tiene {3} criterios activos
    Y el filtro no está vacío

  Escenario: Quitar un criterio lo borra sin tocar los demás
    Cuando elijo la especie {'dog'}
    Y elijo el sexo {'female'}
    Y quito la especie
    Entonces el filtro tiene {1} criterios activos
    Y el filtro no tiene especie
    Y el filtro tiene el sexo {'female'}

  Esquema del escenario: El tramo de edad se traduce a meses
    Cuando elijo el tramo de edad <tramo>
    Entonces el filtro acota la edad entre <desde> y <hasta> meses

    Ejemplos:
      | tramo      | desde | hasta |
      | 'cachorro' |   0   |  12   |
      | 'joven'    |  13   |  36   |
      | 'adulto'   |  37   | null  |
