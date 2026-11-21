/// Traduce los mensajes de error de Supabase Auth al español.
String translateAuthError(String message, {String? code}) {
  // El codigo manda sobre el texto: es estable entre versiones del servidor.
  const byCode = <String, String>{
    'invalid_credentials':   'Correo o contraseña incorrectos',
    'email_not_confirmed':   'Tu correo no está confirmado todavía. Revisa la '
        'bandeja de entrada o pide al administrador que desactive la '
        'verificación de correo.',
    'user_already_exists':   'Este correo ya está registrado',
    'email_exists':          'Este correo ya está registrado',
    'weak_password':         'La contraseña debe tener al menos 6 caracteres',
    'over_request_rate_limit': 'Demasiados intentos, espera un momento',
    'over_email_send_rate_limit':
        'Se enviaron demasiados correos. Espera unos minutos.',
    'user_not_found':        'No existe una cuenta con ese correo',
    'validation_failed':     'Revisa los datos antes de continuar',
    'signup_disabled':       'El registro está desactivado en este momento',
    'email_provider_disabled':
        'El acceso con correo y contraseña está desactivado en el servidor. '
        'Actívalo en Supabase: Authentication → Sign In / Providers → Email '
        '→ Enable email provider.',
    'provider_disabled':
        'El acceso con correo y contraseña está desactivado en el servidor. '
        'Actívalo en Supabase: Authentication → Sign In / Providers → Email '
        '→ Enable email provider.',
    // El formato es valido: Supabase comprueba que el buzon exista de verdad.
    'email_address_invalid':
        'Supabase no reconoce este correo como una dirección real. Usa un '
        'buzón que exista; para pruebas sirve un alias tuyo con "+", '
        'por ejemplo nombre+refugio@gmail.com.',
    'email_address_not_authorized':
        'Este correo no está autorizado para registrarse',
  };

  final mapped = byCode[code];
  if (mapped != null) return mapped;

  const translations = <String, String>{
    'Invalid login credentials': 'Correo o contraseña incorrectos',
    'Email not confirmed': 'Tu correo no está confirmado todavía. Revisa la '
        'bandeja de entrada o pide al administrador que desactive la '
        'verificación de correo.',
    'User already registered': 'Este correo ya está registrado',
    'already been registered': 'Este correo ya está registrado',
    'Password should be': 'La contraseña debe tener al menos 6 caracteres',
    'rate limit': 'Demasiados intentos, espera un momento',
    'For security purposes': 'Espera unos segundos antes de volver a intentarlo',
    'Unable to validate email address': 'Correo electrónico no válido',
    'User not found': 'No existe una cuenta con ese correo',
    'Email signups are disabled':
        'El acceso con correo y contraseña está desactivado en el servidor. '
        'Actívalo en Supabase: Authentication → Sign In / Providers → Email '
        '→ Enable email provider.',
    'Email logins are disabled':
        'El acceso con correo y contraseña está desactivado en el servidor. '
        'Actívalo en Supabase: Authentication → Sign In / Providers → Email '
        '→ Enable email provider.',
    'Network': 'Sin conexión. Revisa tu internet e intenta de nuevo',
    'SocketException': 'Sin conexión. Revisa tu internet e intenta de nuevo',
  };

  for (final entry in translations.entries) {
    if (message.contains(entry.key)) return entry.value;
  }

  if (message.toLowerCase().contains('invalid')) {
    return 'Correo electrónico no válido';
  }

  return message;
}
