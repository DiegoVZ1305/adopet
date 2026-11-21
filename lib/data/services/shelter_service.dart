import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/query_limits.dart';
import '../models/pet.dart';
import '../models/shelter.dart';
import 'storage_service.dart';

class ShelterService {
  ShelterService({SupabaseClient? client, StorageService? storage})
      : _client  = client ?? Supabase.instance.client,
        _storage = storage ?? StorageService(client: client);

  final SupabaseClient _client;
  final StorageService _storage;

  /// Lista de refugios sin conteo de mascotas (uso general/mapa)
  Future<List<Shelter>> getShelters() async {
    final data = await _client
        .from('shelters')
        .select()
        .order('name')
        .limit(QueryLimits.catalog);
    return (data as List)
        .map((e) => Shelter.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Lista de refugios con el numero de mascotas disponibles.
  Future<List<Shelter>> getSheltersWithPetCount() async {
    final data = await _client
        .from('shelters')
        .select('*, pets(count)')
        .order('name')
        .limit(QueryLimits.catalog);
    return (data as List)
        .map((e) => Shelter.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Refugio del usuario autenticado.
  Future<Shelter?> getMyShelter() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;

    final data = await _client
        .from('shelters')
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    if (data == null) return null;
    return Shelter.fromJson(data);
  }

  /// Actualiza los datos del refugio del usuario.
  Future<void> updateShelter({
    required String shelterId,
    String? name,
    String? description,
    String? address,
    String? phone,
    String? email,
    String? imageUrl,
    String? qrUrl,
    double? latitude,
    double? longitude,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (description != null) updates['description'] = description;
    if (address != null) updates['address'] = address;
    if (phone != null) updates['phone'] = phone;
    if (email != null) updates['email'] = email;
    if (imageUrl != null) updates['image_url'] = imageUrl;
    if (qrUrl != null) updates['qr_url'] = qrUrl;
    if (latitude != null) updates['latitude'] = latitude;
    if (longitude != null) updates['longitude'] = longitude;

    if (updates.isEmpty) return;

    await _client
        .from('shelters')
        .update(updates)
        .eq('id', shelterId);
  }

  /// Sube la foto del refugio y devuelve su URL publica.
  Future<String> uploadShelterImage(
          String shelterId, Uint8List bytes, String ext) =>
      _storage.uploadShelterCover(shelterId, bytes, ext);

  /// Sube el QR del refugio y devuelve su URL publica.
  Future<String> uploadQrImage(
          String shelterId, Uint8List bytes, String ext) =>
      _storage.uploadShelterQr(shelterId, bytes, ext);

  /// Mascotas disponibles (no adoptadas) de un refugio específico.
  Future<List<Pet>> getPetsByShelter(String shelterId) async {
    final data = await _client
        .from('pets_detailed')
        .select()
        .eq('shelter_id', shelterId)
        .eq('is_adopted', false)
        .order('created_at', ascending: false)
        .limit(QueryLimits.catalog);
    return (data as List)
        .map((e) => Pet.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
