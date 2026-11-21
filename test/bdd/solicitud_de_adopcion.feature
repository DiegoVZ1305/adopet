# language: es
@bdd
Característica: Solicitud de adopción

  Una solicitud nace pendiente y el refugio la resuelve. El estado manda lo
  que ve cada parte, así que cada uno tiene una etiqueta propia en español y
  los tres son excluyentes entre sí.

  Antecedentes:
    Dado que solicito la adopción de {'Luna'}

  Escenario: La solicitud nace pendiente
    Entonces la solicitud está pendiente
    Y la solicitud no está aprobada
    Y la solicitud no está rechazada
    Y la solicitud se muestra como {'Pendiente'}
    Y la solicitud recuerda la mascota {'Luna'}

  Regla: El refugio resuelve la solicitud

    Esquema del escenario: Resolver la solicitud cambia su etiqueta
      Cuando el refugio resuelve la solicitud como <estado>
      Entonces la solicitud no está pendiente
      Y la solicitud se muestra como <etiqueta>

      Ejemplos:
        | estado       | etiqueta     |
        | 'approved'   | 'Aprobada'   |
        | 'rejected'   | 'Rechazada'  |

    Escenario: Aprobar excluye rechazar
      Cuando el refugio resuelve la solicitud como {'approved'}
      Entonces la solicitud está aprobada
      Y la solicitud no está rechazada

  Escenario: Un estado desconocido se muestra tal cual en vez de romper
    Cuando el refugio resuelve la solicitud como {'cancelled'}
    Entonces la solicitud se muestra como {'cancelled'}
    Y la solicitud no está pendiente
