# language: es
@bdd
Característica: Registro de cuenta

  El registro exige nombre, correo y una contraseña repetida. Igual que el
  login, valida en el cliente antes de llamar a Supabase y muestra un solo
  error: el primero de la lista, para no llenar la pantalla de avisos.

  Antecedentes:
    Dado que abro la pantalla de registro

  Escenario: El formulario pide los cuatro datos
    Entonces veo el campo {'Nombre completo'}
    Y veo el campo {'Correo electrónico'}
    Y veo el campo {'Contraseña'}
    Y veo el campo {'Confirmar contraseña'}
    Y veo el botón {'Crear cuenta'}

  Escenario: Un nombre de menos de tres letras no sale de la pantalla
    Cuando escribo {'Pa'} en el campo {'Nombre completo'}
    Y escribo {'pablo@ejemplo.com'} en el campo {'Correo electrónico'}
    Y escribo {'secreta123'} en el campo {'Contraseña'}
    Y escribo {'secreta123'} en el campo {'Confirmar contraseña'}
    Y pulso el botón {'Crear cuenta'}
    Entonces veo el texto {'El nombre debe tener al menos 3 caracteres'}

  Escenario: Dos contraseñas distintas no sale de la pantalla
    Cuando escribo {'Pablo Vargas'} en el campo {'Nombre completo'}
    Y escribo {'pablo@ejemplo.com'} en el campo {'Correo electrónico'}
    Y escribo {'secreta123'} en el campo {'Contraseña'}
    Y escribo {'secreta124'} en el campo {'Confirmar contraseña'}
    Y pulso el botón {'Crear cuenta'}
    Entonces veo el texto {'Las contraseñas no coinciden'}

  Escenario: Solo se muestra el primer error
    Cuando pulso el botón {'Crear cuenta'}
    Entonces veo el texto {'Ingrese su nombre'}
    Y no veo el texto {'Ingrese su correo'}
