# language: es
@bdd
Característica: Permisos por rol

  Hay tres roles con rango creciente: adoptante, refugio y administración.
  La interfaz decide qué muestra a partir del perfil, así que los permisos
  tienen que salir del rol y de nada más.

  Esquema del escenario: Cada rol tiene los permisos de su rango
    Dado un perfil con el rol <rol>
    Entonces que el perfil gestione mascotas es <gestiona>
    Y que el perfil sea administración es <admin>
    Y que el perfil sea refugio es <refugio>
    Y que el perfil sea adoptante es <adoptante>

    Ejemplos:
      | rol          | gestiona | admin | refugio | adoptante |
      | 'adoptante'  | false    | false | false   | true      |
      | 'refugio'    | true     | false | true    | false     |
      | 'admin'      | true     | true  | false   | false     |

  Escenario: Un rol que llega vacío desde la base se trata como adoptante
    Dado un perfil sin rol declarado
    Entonces que el perfil sea adoptante es {true}
    Y que el perfil gestione mascotas es {false}

  Escenario: Ascender a refugio no toca el resto del perfil
    Dado un perfil con el rol {'adoptante'}
    Cuando se le cambia el rol a {'refugio'}
    Entonces que el perfil gestione mascotas es {true}
    Y el perfil conserva su identificador
