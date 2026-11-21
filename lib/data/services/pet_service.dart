import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/query_limits.dart';
import '../models/pet.dart';
import '../models/pet_filter.dart';

class PetService {
  PetService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Vista con las etiquetas del catalogo y la galeria ya resueltas.
  static const _petsView = 'pets_detailed';

  /// Listado público: solo las mascotas disponibles.
  Future<List<Pet>> getPets({
    PetFilter? filter,
    String? search,
    String? species,
  }) async {
    var query = _client
        .from(_petsView)
        .select()
        .eq('is_adopted', false);

    if (species != null && species != 'all') {
      query = query.eq('species', species);
    }
    if (filter?.species != null) {
      query = query.eq('species', filter!.species!);
    }
    if (filter?.gender != null) {
      query = query.eq('gender', filter!.gender!);
    }
    if (filter?.ageRange != null) {
      final (min, max) = filter!.ageMonthsRange;
      if (min != null) query = query.gte('age_months', min);
      if (max != null) query = query.lte('age_months', max);
    }
    if (search != null && search.trim().isNotEmpty) {
      query = query.ilike('name', '%${search.trim()}%');
    }

    final data = await query
        .order('created_at', ascending: false)
        .limit(QueryLimits.catalog);

    return (data as List)
        .map((e) => Pet.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Todas las mascotas del refugio actual, adoptadas incluidas.
  Future<List<Pet>> getMyPets() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final shelter = await _client
        .from('shelters')
        .select('id')
        .eq('user_id', user.id)
        .maybeSingle();

    if (shelter == null) return [];

    final data = await _client
        .from(_petsView)
        .select()
        .eq('shelter_id', shelter['id'])
        .order('created_at', ascending: false)
        .limit(QueryLimits.catalog);

    return (data as List)
        .map((e) => Pet.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Crear mascota
  Future<void> createPet({
    required String name,
    required String species,
    String? breed,
    int? ageMonths,
    String? gender,
    String? description,
    String? imageUrl,
    List<String> extraImages = const [],
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('No hay usuario autenticado');

    final shelter = await _client
        .from('shelters')
        .select('id')
        .eq('user_id', user.id)
        .maybeSingle();

    if (shelter == null) {
      throw Exception(
          'No se encontró un refugio asociado a tu cuenta. '
          'Asegúrate de que tu solicitud fue aprobada.');
    }

    // .select('id') para saber a qué mascota colgar la galería.
    final created = await _client.from('pets').insert({
      'shelter_id': shelter['id'],
      ...Pet(
        id: '',
        name: name,
        species: species,
        breed: breed,
        ageMonths: ageMonths,
        gender: gender,
        description: description,
        imageUrl: imageUrl,
      ).toJson(),
    }).select('id').single();

    await _setImages(created['id'] as String, extraImages);
  }

  // Actualizar mascota
  Future<void> updatePet({
    required String petId,
    required String name,
    required String species,
    String? breed,
    int? ageMonths,
    String? gender,
    String? description,
    String? imageUrl,
    List<String> extraImages = const [],
  }) async {
    final payload = Pet(
      id: petId,
      name: name,
      species: species,
      breed: breed,
      ageMonths: ageMonths,
      gender: gender,
      description: description,
      imageUrl: imageUrl,
    ).toJson()
      // updatePet no decide adopciones; eso lo hace AdoptionService.approve().
      ..remove('is_adopted');

    await _client.from('pets').update(payload).eq('id', petId);
    await _setImages(petId, extraImages);
  }

  /// Reemplaza la galería completa de una mascota.
  Future<void> _setImages(String petId, List<String> urls) async {
    await _client.rpc('set_pet_images', params: {
      'target_pet': petId,
      'urls':       urls,
    });
  }

  // Eliminar mascota
  Future<void> deletePet(String petId) async {
    await _client.from('pets').delete().eq('id', petId);
  }

  /// Admin: todas las mascotas de todos los refugios (incluye adoptadas).
  Future<List<Map<String, dynamic>>> getAllPetsAdmin() async {
    final data = await _client
        .from('pets')
        .select('*, shelters(name), pet_images(url, position)')
        .order('created_at', ascending: false)
        .limit(QueryLimits.adminTable);
    return List<Map<String, dynamic>>.from(data as List);
  }
}
