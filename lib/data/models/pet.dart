class Pet {
  final String id;
  final String? shelterId;
  final String name;
  final String species;
  final String? breed;
  final int? ageMonths;
  final String? gender;
  final String? description;
  final String? imageUrl;
  final bool isAdopted;
  final List<String> extraImages;

  const Pet({
    required this.id,
    this.shelterId,
    required this.name,
    required this.species,
    this.breed,
    this.ageMonths,
    this.gender,
    this.description,
    this.imageUrl,
    this.isAdopted = false,
    this.extraImages = const [],
  });

  factory Pet.fromJson(Map<String, dynamic> json) => Pet(
        id:          json['id'] as String,
        shelterId:   json['shelter_id'] as String?,
        name:        json['name'] as String,
        species:     json['species'] as String,
        breed:       json['breed'] as String?,
        ageMonths:   (json['age_months'] as num?)?.toInt(),
        gender:      json['gender'] as String?,
        description: json['description'] as String?,
        imageUrl:    json['image_url'] as String?,
        isAdopted:   json['is_adopted'] as bool? ?? false,
        extraImages: _extraImages(json),
      );

  /// La galería llega en dos formas según la consulta:
  static List<String> _extraImages(Map<String, dynamic> json) {
    final aggregated = json['extra_images'];
    if (aggregated is List) {
      return aggregated.whereType<String>().toList();
    }

    final rows = json['pet_images'];
    if (rows is List) {
      final ordered = rows.whereType<Map>().toList()
        ..sort((a, b) {
          final pa = (a['position'] as num?)?.toInt() ?? 0;
          final pb = (b['position'] as num?)?.toInt() ?? 0;
          return pa.compareTo(pb);
        });
      return ordered
          .map((row) => row['url'])
          .whereType<String>()
          .toList();
    }

    return const [];
  }

  /// Campos que escribe la app, con los nombres de columna de Supabase.
  Map<String, dynamic> toJson() => {
        'name':        name,
        'species':     species,
        'breed':       breed,
        'age_months':  ageMonths,
        'gender':      gender,
        'description': description,
        'image_url':   imageUrl,
        'is_adopted':  isAdopted,
      };

  Pet copyWith({
    String? id,
    String? shelterId,
    String? name,
    String? species,
    String? breed,
    int? ageMonths,
    String? gender,
    String? description,
    String? imageUrl,
    bool? isAdopted,
    List<String>? extraImages,
  }) =>
      Pet(
        id:          id ?? this.id,
        shelterId:   shelterId ?? this.shelterId,
        name:        name ?? this.name,
        species:     species ?? this.species,
        breed:       breed ?? this.breed,
        ageMonths:   ageMonths ?? this.ageMonths,
        gender:      gender ?? this.gender,
        description: description ?? this.description,
        imageUrl:    imageUrl ?? this.imageUrl,
        isAdopted:   isAdopted ?? this.isAdopted,
        extraImages: extraImages ?? this.extraImages,
      );

  @override
  bool operator ==(Object other) =>
      other is Pet && other.id == id && other.isAdopted == isAdopted;

  @override
  int get hashCode => Object.hash(id, isAdopted);

  /// Todas las fotos: imagen principal mas las extra.
  List<String> get allImages {
    final list = <String>[];
    if (imageUrl != null && imageUrl!.isNotEmpty) list.add(imageUrl!);
    list.addAll(extraImages);
    return list;
  }

  String get ageLabel {
    if (ageMonths == null) return 'Edad desconocida';
    if (ageMonths! < 12) return '$ageMonths ${ageMonths == 1 ? "mes" : "meses"}';
    final years = ageMonths! ~/ 12;
    return '$years ${years == 1 ? "año" : "años"}';
  }
}
