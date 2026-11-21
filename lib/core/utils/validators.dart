/// Validaciones de los formularios de autenticación.
class Validators {
  /// Acepta `algo@dominio.tld`: exige arroba y punto en el dominio.
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Mínimo que exige Supabase Auth por defecto.
  static const int minPasswordLength = 6;

  static const int minNameLength = 3;

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Ingrese su correo';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Correo electrónico no válido';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Ingrese su contraseña';
    }
    if (password.length < minPasswordLength) {
      return 'Debe tener al menos $minPasswordLength caracteres';
    }
    return null;
  }

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Ingrese su nombre';
    }
    if (name.length < minNameLength) {
      return 'El nombre debe tener al menos $minNameLength caracteres';
    }
    return null;
  }

  static String? validatePasswordConfirmation(
    String? password,
    String? confirmation,
  ) {
    if ((confirmation ?? '').isEmpty) {
      return 'Repita su contraseña';
    }
    if (password != confirmation) {
      return 'Las contraseñas no coinciden';
    }
    return null;
  }

  /// Primer error de una lista de validaciones, o `null` si todas pasan.
  static String? firstError(List<String?> results) {
    for (final result in results) {
      if (result != null) return result;
    }
    return null;
  }
}
