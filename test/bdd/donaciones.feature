# language: es
@bdd
Característica: Registro de donaciones

  La transferencia se hace fuera de la aplicación, con el QR bancario del
  refugio. La persona solo declara después cuánto mandó, así que una donación
  nace «declarada» y es el refugio quien la pasa a «confirmada» cuando ve el
  dinero en su cuenta. Los reportes separan lo declarado de lo recibido.

  Antecedentes:
    Dado que registro una donación de {150.0} bolivianos

  Escenario: Una donación recién registrada queda por confirmar
    Entonces la donación está declarada
    Y la donación no está confirmada
    Y la donación se muestra como {'Por confirmar'}
    Y el monto se muestra como {'Bs. 150.00'}

  Escenario: El refugio confirma haber recibido el dinero
    Cuando el refugio pasa la donación a {'confirmed'}
    Entonces la donación está confirmada
    Y la donación no está declarada
    Y la donación se muestra como {'Confirmada'}

  Escenario: El refugio marca que el dinero no llegó
    Cuando el refugio pasa la donación a {'rejected'}
    Entonces la donación no está confirmada
    Y la donación no está declarada
    Y la donación se muestra como {'No recibida'}

  Escenario: Cambiar de estado cuenta como otra donación para los reportes
    Cuando el refugio pasa la donación a {'confirmed'}
    Entonces la donación ya no es igual a la que registré
