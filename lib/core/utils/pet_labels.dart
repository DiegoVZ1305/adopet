import 'package:flutter/material.dart';

/// Nombres y formatos de los campos de mascota y refugio en español.
class PetLabels {
  PetLabels._();

  /// Codigos de `catalog.species`. Si añades una especie en la base, va aqui.
  static const List<String> speciesCodes = ['dog', 'cat', 'other'];

  /// Codigos de `catalog.genders`.
  static const List<String> genderCodes = ['male', 'female'];

  /// Nombre visible de cada columna de `pets`.
  static const Map<String, String> pet = {
    'name':            'Nombre',
    'species':         'Especie',
    'breed':           'Raza',
    'gender':          'Género',
    'age_months':      'Edad',
    'is_adopted':      'Estado',
    'color':           'Color',
    'size':            'Tamaño',
    'weight_kg':       'Peso (kg)',
    'vaccinated':      'Vacunado',
    'dewormed':        'Desparasitado',
    'sterilized':      'Esterilizado',
    'microchip':       'Microchip',
    'personality':     'Personalidad',
    'health_notes':    'Notas de salud',
    'good_with_kids':  'Con niños',
    'good_with_dogs':  'Con perros',
    'good_with_cats':  'Con gatos',
  };

  /// Nombre visible de cada columna de `shelters`.
  static const Map<String, String> shelter = {
    'name':        'Refugio',
    'description': 'Descripción',
    'address':     'Dirección',
    'phone':       'Teléfono',
    'email':       'Correo',
  };

  /// Columnas internas de `pets` que no se muestran.
  static const Set<String> petSkip = {
    'id', 'shelter_id', 'image_url', 'extra_images',
    'created_at', 'updated_at', 'qr_url',
  };

  /// Columnas internas de `shelters` que no se muestran.
  static const Set<String> shelterSkip = {
    'id', 'user_id', 'image_url', 'lat', 'lng',
    'latitude', 'longitude', 'created_at', 'updated_at',
  };

  static String species(dynamic v) => switch (v?.toString() ?? '') {
        'dog'   => 'Perro',
        'cat'   => 'Gato',
        'other' => 'Otro',
        final s => s,
      };

  /// Icono de la especie, en lugar de los emojis que habia antes: estos
  /// dependian de la fuente del sistema y cambiaban de aspecto en cada
  /// plataforma.
  ///
  /// Material no trae iconos de perro ni de gato, asi que no se intenta
  /// distinguirlos con dibujos que no corresponden: la huella es comun y
  /// la especie se lee en el texto que la acompana.
  static IconData speciesIcon(dynamic v) =>
      (v?.toString() ?? '') == 'other' ? Icons.pets_outlined : Icons.pets;

  static String gender(dynamic v) {
    final s = v?.toString() ?? '';
    return s == 'male' ? 'Macho' : s == 'female' ? 'Hembra' : s;
  }

  /// Edad en meses convertida a meses o años.
  static String age(dynamic v) {
    final m = v is int ? v : int.tryParse(v?.toString() ?? '');
    if (m == null) return 'Desconocida';
    if (m < 12) return '$m ${m == 1 ? "mes" : "meses"}';
    final y = m ~/ 12;
    return '$y ${y == 1 ? "año" : "años"}';
  }

  /// Valor de una columna listo para mostrar, según su clave.
  static String value(String key, dynamic val) {
    if (val == null) return '';
    return switch (key) {
      'species'    => species(val),
      'gender'     => gender(val),
      'age_months' => age(val),
      'is_adopted' =>
        val == true ? 'Ya fue adoptado' : 'Disponible para adopción',
      _ => val is bool ? (val ? 'Sí' : 'No') : val.toString(),
    };
  }
}
