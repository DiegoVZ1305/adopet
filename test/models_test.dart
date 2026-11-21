import 'package:adoptapet/data/models/donation.dart';
import 'package:adoptapet/data/models/message.dart';
import 'package:adoptapet/data/models/pet.dart';
import 'package:adoptapet/data/models/shelter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pet.fromJson', () {
    test('lee las columnas de Supabase', () {
      final pet = Pet.fromJson({
        'id': 'p1',
        'shelter_id': 's1',
        'name': 'Luna',
        'species': 'dog',
        'breed': 'Mestiza',
        'age_months': 18,
        'gender': 'female',
        'description': 'Tranquila',
        'image_url': 'https://ejemplo/luna.jpg',
        'is_adopted': false,
        'extra_images': ['https://ejemplo/luna2.jpg'],
      });

      expect(pet.name, 'Luna');
      expect(pet.ageMonths, 18);
      expect(pet.extraImages, hasLength(1));
      expect(pet.allImages, hasLength(2));
    });

    test('acepta age_months como double', () {
      // PostgREST devuelve los numeric como double; el 'as int?' anterior
      // lanzaba CastError al leerlos.
      final pet = Pet.fromJson({
        'id': 'p1',
        'name': 'Luna',
        'species': 'dog',
        'age_months': 18.0,
      });
      expect(pet.ageMonths, 18);
    });

    test('tolera los campos opcionales ausentes', () {
      final pet = Pet.fromJson({
        'id': 'p1',
        'name': 'Sin datos',
        'species': 'other',
      });

      expect(pet.ageMonths, isNull);
      expect(pet.isAdopted, isFalse);
      expect(pet.extraImages, isEmpty);
      expect(pet.allImages, isEmpty);
      expect(pet.ageLabel, 'Edad desconocida');
    });
  });

  group('Pet.toJson', () {
    test('no incluye las columnas que pone el servidor', () {
      final json = const Pet(id: 'p1', name: 'Luna', species: 'dog').toJson();

      expect(json.containsKey('id'), isFalse);
      expect(json.containsKey('shelter_id'), isFalse);
      expect(json.containsKey('created_at'), isFalse);
    });

    test('no incluye extra_images: ya no es columna', () {
      // Tras la normalizacion la galeria vive en pet_images y se guarda con
      // set_pet_images. Mandarla en el insert daria error de columna.
      final json = const Pet(
        id: 'p1',
        name: 'Luna',
        species: 'dog',
        extraImages: ['https://ejemplo/a.jpg'],
      ).toJson();

      expect(json.containsKey('extra_images'), isFalse);
      // image_url si sigue siendo columna: es la portada, un solo valor.
      expect(json.containsKey('image_url'), isTrue);
    });

    test('ida y vuelta conserva los campos editables', () {
      const original = Pet(
        id: 'p1',
        name: 'Luna',
        species: 'dog',
        breed: 'Mestiza',
        ageMonths: 18,
        gender: 'female',
        description: 'Tranquila',
        imageUrl: 'https://ejemplo/luna.jpg',
        extraImages: ['https://ejemplo/luna2.jpg'],
      );

      // La galeria se guarda aparte, asi que se reinyecta como lo haria la
      // vista pets_detailed al volver a leer.
      final copy = Pet.fromJson({
        ...original.toJson(),
        'id': 'p1',
        'extra_images': original.extraImages,
      });

      expect(copy.name, original.name);
      expect(copy.species, original.species);
      expect(copy.breed, original.breed);
      expect(copy.ageMonths, original.ageMonths);
      expect(copy.gender, original.gender);
      expect(copy.description, original.description);
      expect(copy.imageUrl, original.imageUrl);
      expect(copy.extraImages, original.extraImages);
    });
  });

  group('galeria normalizada', () {
    test('lee el array agregado de pets_detailed', () {
      final pet = Pet.fromJson({
        'id': 'p1',
        'name': 'Luna',
        'species': 'dog',
        'image_url': 'https://ejemplo/portada.jpg',
        'extra_images': ['https://ejemplo/a.jpg', 'https://ejemplo/b.jpg'],
      });

      expect(pet.extraImages, hasLength(2));
      expect(pet.allImages.first, 'https://ejemplo/portada.jpg');
      expect(pet.allImages, hasLength(3));
    });

    test('lee las filas incrustadas de pet_images y respeta position', () {
      // Forma que devuelve pets?select=*,pet_images(url,position).
      // Llegan desordenadas a proposito.
      final pet = Pet.fromJson({
        'id': 'p1',
        'name': 'Luna',
        'species': 'dog',
        'image_url': 'https://ejemplo/portada.jpg',
        'pet_images': [
          {'url': 'https://ejemplo/tercera.jpg', 'position': 3},
          {'url': 'https://ejemplo/primera.jpg', 'position': 1},
          {'url': 'https://ejemplo/segunda.jpg', 'position': 2},
        ],
      });

      expect(pet.extraImages, [
        'https://ejemplo/primera.jpg',
        'https://ejemplo/segunda.jpg',
        'https://ejemplo/tercera.jpg',
      ]);
      expect(pet.allImages.first, 'https://ejemplo/portada.jpg');
    });

    test('el array agregado tiene prioridad sobre las filas', () {
      final pet = Pet.fromJson({
        'id': 'p1',
        'name': 'Luna',
        'species': 'dog',
        'extra_images': ['https://ejemplo/vista.jpg'],
        'pet_images': [
          {'url': 'https://ejemplo/incrustada.jpg', 'position': 1},
        ],
      });

      expect(pet.extraImages, ['https://ejemplo/vista.jpg']);
    });

    test('sin galeria no revienta', () {
      final pet = Pet.fromJson({
        'id': 'p1',
        'name': 'Luna',
        'species': 'dog',
        'pet_images': <Map<String, dynamic>>[],
      });

      expect(pet.extraImages, isEmpty);
      expect(pet.allImages, isEmpty);
    });

    test('descarta filas sin url utilizable', () {
      final pet = Pet.fromJson({
        'id': 'p1',
        'name': 'Luna',
        'species': 'dog',
        'pet_images': [
          {'url': 'https://ejemplo/buena.jpg', 'position': 1},
          {'url': null, 'position': 2},
          {'position': 3},
        ],
      });

      expect(pet.extraImages, ['https://ejemplo/buena.jpg']);
    });
  });

  group('Pet.ageLabel', () {
    test('usa meses por debajo del ano y singular cuando toca', () {
      expect(const Pet(id: '1', name: 'a', species: 'dog', ageMonths: 1)
          .ageLabel, '1 mes');
      expect(const Pet(id: '1', name: 'a', species: 'dog', ageMonths: 11)
          .ageLabel, '11 meses');
    });

    test('usa anos desde los doce meses', () {
      expect(const Pet(id: '1', name: 'a', species: 'dog', ageMonths: 12)
          .ageLabel, '1 año');
      expect(const Pet(id: '1', name: 'a', species: 'dog', ageMonths: 30)
          .ageLabel, '2 años');
    });
  });

  group('igualdad de modelos', () {
    test('Pet cambia de identidad al ser adoptada', () {
      const disponible = Pet(id: 'p1', name: 'Luna', species: 'dog');
      final adoptada = disponible.copyWith(isAdopted: true);

      expect(disponible == disponible.copyWith(), isTrue);
      expect(disponible == adoptada, isFalse);
      expect(disponible.hashCode == adoptada.hashCode, isFalse);
    });

    test('Message cambia de identidad al marcarse leido', () {
      final sinLeer = Message(
        id: 'm1',
        chatId: 'c1',
        senderId: 'u1',
        content: 'hola',
        isRead: false,
        createdAt: DateTime.utc(2026),
      );
      final leido = sinLeer.copyWith(isRead: true);

      expect(sinLeer == leido, isFalse);
      expect(leido == leido.copyWith(isRead: true), isTrue);
    });

    test('Shelter se identifica solo por id', () {
      final a = Shelter.fromJson(
          {'id': 's1', 'name': 'Refugio', 'latitude': 1.0, 'longitude': 2.0});
      final b = Shelter.fromJson(
          {'id': 's1', 'name': 'Refugio renombrado', 'latitude': 9.0,
           'longitude': 9.0});

      expect(a == b, isTrue);
    });
  });

  group('Shelter.fromJson', () {
    test('acepta latitude/longitude y tambien lat/lng antiguos', () {
      final nuevo = Shelter.fromJson(
          {'id': 's1', 'name': 'R', 'latitude': -17.78, 'longitude': -63.18});
      expect(nuevo.latitude, closeTo(-17.78, 0.001));

      final viejo = Shelter.fromJson(
          {'id': 's1', 'name': 'R', 'lat': -17.78, 'lng': -63.18});
      expect(viejo.latitude, closeTo(-17.78, 0.001));
    });

    test('sin coordenadas cae en cero en lugar de reventar', () {
      final sinCoords = Shelter.fromJson({'id': 's1', 'name': 'R'});
      expect(sinCoords.latitude, 0);
      expect(sinCoords.longitude, 0);
    });

    test('lee petCount del conteo anidado de Supabase', () {
      final conConteo = Shelter.fromJson({
        'id': 's1',
        'name': 'R',
        'pets': [
          {'count': 7}
        ],
      });
      expect(conConteo.petCount, 7);
    });
  });

  group('Donation', () {
    test('una donacion nueva nace por confirmar', () {
      final d = Donation.fromJson({
        'id': 'd1',
        'user_id': 'u1',
        'shelter_id': 's1',
        'amount': 150,
        'created_at': '2026-11-19T10:00:00Z',
      });

      // La app no verifica la transferencia con el banco.
      expect(d.status, 'declared');
      expect(d.isDeclared, isTrue);
      expect(d.isConfirmed, isFalse);
      expect(d.statusLabel, 'Por confirmar');
      expect(d.formattedAmount, 'Bs. 150.00');
      expect(d.currency, 'BOB');
    });

    test('el refugio puede confirmarla', () {
      final d = Donation.fromJson({
        'id': 'd1',
        'user_id': 'u1',
        'shelter_id': 's1',
        'amount': 20.5,
        'status': 'confirmed',
        'created_at': '2026-11-19T10:00:00Z',
      });

      expect(d.isConfirmed, isTrue);
      expect(d.statusLabel, 'Confirmada');
      expect(d.formattedAmount, 'Bs. 20.50');
    });
  });
}
