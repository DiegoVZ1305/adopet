import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/query_limits.dart';
import '../models/adoption_request.dart';

class AdoptionService {
  AdoptionService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Id del usuario autenticado; lanza un error legible si no hay sesion.
  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('No hay una sesion activa');
    return id;
  }

  static const _baseSelect = '*, pets(name, image_url, species), shelters(name)';

  Future<void> requestAdoption({
    required String petId,
    required String shelterId,
    String? message,
  }) async {
    try {
      await _client.from('adoption_requests').insert({
        'user_id':    _userId,
        'pet_id':     petId,
        'shelter_id': shelterId,
        'status':     'pending',
        'message':    message,
      });
    } on PostgrestException catch (e) {
      // 23505: choca con adoption_requests_pendiente_key.
      if (e.code == '23505') {
        throw StateError('Ya tienes una solicitud pendiente para esta mascota.');
      }
      rethrow;
    }
  }

  // Adoptante: no necesita profiles (ve sus propias solicitudes)
  Future<List<AdoptionRequest>> getMyRequests() async {
    final data = await _client
        .from('adoption_requests')
        .select(_baseSelect)
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .limit(QueryLimits.userList);

    return (data as List)
        .map((e) => AdoptionRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Refugio: dos pasos para obtener profiles (user_id → auth.users, no profiles)
  Future<List<AdoptionRequest>> getShelterRequests() async {
    final shelter = await _client
        .from('shelters')
        .select('id')
        .eq('user_id', _userId)
        .maybeSingle();

    if (shelter == null) return [];

    final raw = List<Map<String, dynamic>>.from(
      await _client
          .from('adoption_requests')
          .select(_baseSelect)
          .eq('shelter_id', shelter['id'] as String)
          .order('created_at', ascending: false)
          .limit(QueryLimits.userList) as List,
    );

    if (raw.isEmpty) return [];

    final userIds = raw.map((r) => r['user_id'] as String).toSet().toList();
    final profiles = List<Map<String, dynamic>>.from(
      await _client
          .from('profiles')
          .select('id, full_name, email')
          .inFilter('id', userIds) as List,
    );
    final profileMap = {for (final p in profiles) p['id'] as String: p};

    return raw.map((r) {
      final copy = Map<String, dynamic>.from(r);
      copy['profiles'] = profileMap[r['user_id'] as String];
      return AdoptionRequest.fromJson(copy);
    }).toList();
  }

  /// Aprueba la solicitud, marca la mascota como adoptada y rechaza al
  /// resto, todo en una transaccion del servidor.
  ///
  /// Antes eran tres escrituras sueltas desde aqui: si fallaba una a
  /// mitad, quedaba una mascota adoptada con solicitudes pendientes.
  Future<void> approve(String requestId) async {
    try {
      await _client.rpc('approve_adoption_request', params: {
        'request_id': requestId,
      });
    } on PostgrestException catch (e) {
      // PGRST202: la funcion no esta en la base. Pasa cuando falta aplicar
      // supabase/migrations/..._integridad_adopciones.sql.
      if (e.code == 'PGRST202') {
        throw StateError(
          'Falta aplicar la migración de integridad en Supabase. '
          'Ejecuta supabase/migrations/20261120000000_integridad_adopciones.sql '
          'en el SQL Editor.',
        );
      }
      rethrow;
    }
  }

  Future<void> reject(String requestId, {String? note}) async {
    await _client.from('adoption_requests').update({
      'status':     'rejected',
      'admin_note': note,
    }).eq('id', requestId);
  }

  Future<void> cancel(String requestId) async {
    await _client
        .from('adoption_requests')
        .delete()
        .eq('id', requestId)
        .eq('user_id', _userId)
        .eq('status', 'pending');
  }
}
