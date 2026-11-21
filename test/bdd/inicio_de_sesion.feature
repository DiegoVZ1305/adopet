# language: es
@bdd
Característica: Inicio de sesión

  Quien ya tiene cuenta entra con correo y contraseña. El formulario valida
  antes de llamar a Supabase: un dato mal escrito nunca sale de la pantalla,
  así que el error aparece al instante y sin consumir red.

  Antecedentes:
    Dado que abro la pantalla de inicio de sesión

  Escenario: El formulario pide correo y contraseña
    Entonces veo el texto {'Bienvenido de nuevo'}
    Y veo el campo {'Correo electrónico'}
    Y veo el campo {'Contraseña'}
    Y veo el botón {'Iniciar sesión'}

  Escenario: No se ofrece recuperar la contraseña
    Entonces no veo ningún texto que contenga {'Olvidaste'}

  Escenario: Un formulario vacío reclama el correo
    Cuando pulso el botón {'Iniciar sesión'}
    Entonces veo el texto {'Ingrese su correo'}

  Escenario: Un correo sin arroba no sale de la pantalla
    Cuando escribo {'pablo'} en el campo {'Correo electrónico'}
    Y escribo {'secreta123'} en el campo {'Contraseña'}
    Y pulso el botón {'Iniciar sesión'}
    Entonces veo el texto {'Correo electrónico no válido'}

  Escenario: Una contraseña de menos de seis caracteres no sale de la pantalla
    Cuando escribo {'pablo@ejemplo.com'} en el campo {'Correo electrónico'}
    Y escribo {'123'} en el campo {'Contraseña'}
    Y pulso el botón {'Iniciar sesión'}
    Entonces veo el texto {'Debe tener al menos 6 caracteres'}

  Escenario: La contraseña se escribe oculta y se puede revelar
    Entonces el campo {'Contraseña'} oculta lo que se escribe
    Cuando pulso el icono {Icons.visibility_outlined}
    Entonces el campo {'Contraseña'} muestra lo que se escribe
