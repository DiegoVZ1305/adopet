import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/query_limits.dart';
import '../models/user_profile.dart';
import 'storage_service.dart';

class RoleService {
  RoleService({SupabaseClient? client, StorageService? storage})
      : _client  = client ?? Supabase.instance.client,
        _storage = storage ?? StorageService(client: client);

  final SupabaseClient _client;
  final StorageService _storage;

  /// Id del usuario autenticado; lanza un error legible si no hay sesion.
  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('No hay una sesion activa');
    return id;
  }

  // Obtener perfil con rol del usuario actual
  Future<UserProfile?> getMyProfile() async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', _userId)
        .maybeSingle();

    if (data == null) return null;
    return UserProfile.fromJson(data);
  }

  // Actualizar nombre y/o avatar del perfil
  Future<UserProfile> updateProfile({
    required String fullName,
    String? avatarUrl,
  }) async {
    final updates = <String, dynamic>{'full_name': fullName};
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

    final data = await _client
        .from('profiles')
        .update(updates)
        .eq('id', _userId)
        .select()
        .single();

    return UserProfile.fromJson(data);
  }

  // Subir avatar y devolver la URL pública
  Future<String> uploadAvatar(Uint8List bytes, String ext) =>
      _storage.uploadAvatar(_userId, bytes, ext);

  // Solicitar rol de refugio
  Future<void> requestShelterRole({
    required String shelterName,
    required String description,
    String? phone,
    String? address,
  }) async {
    await _client.from('shelter_requests').insert({
      'user_id':      _userId,
      'shelter_name': shelterName,
      'description':  description,
      'phone':        phone,
      'address':      address,
    });
  }

  // Ver mi solicitud actual
  Future<Map<String, dynamic>?> getMyRequest() async {
    final data = await _client
        .from('shelter_requests')
        .select()
        .eq('user_id', _userId)
        .maybeSingle();
    return data;
  }

  // Admin

  Future<List<Map<String, dynamic>>> getPendingRequests() async {
    // Fetch requests primero sin join para evitar problemas de RLS/FK
    final data = await _client
        .from('shelter_requests')
        .select()
        .eq('status', 'pending')
        .order('created_at')
        .limit(QueryLimits.adminTable);

    final requests = List<Map<String, dynamic>>.from(data as List);
    if (requests.isEmpty) return requests;

    // Buscar los nombres de los usuarios en profiles por separado
    final userIds = requests.map((r) => r['user_id'] as String).toList();
    try {
      final profiles = await _client
          .from('profiles')
          .select('id, full_name, email')
          .inFilter('id', userIds);

      final profileMap = {
        for (final p in profiles as List)
          (p as Map<String, dynamic>)['id'] as String: p,
      };

      // Inyectar el perfil en cada request
      return requests.map((r) {
        return {
          ...r,
          'profiles': profileMap[r['user_id'] as String],
        };
      }).toList();
    } catch (_) {
      // Si profiles no es accesible, devolver requests sin perfil
      return requests;
    }
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final data = await _client
        .from('profiles')
        .select()
        .order('created_at', ascending: false)
        .limit(QueryLimits.adminTable);
    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<void> approveRequest(String requestId) async {
    await _client.rpc('approve_shelter_request',
        params: {'request_id': requestId});
  }

  Future<void> rejectRequest(String requestId, {String? note}) async {
    await _client.rpc('reject_shelter_request',
        params: {'request_id': requestId, 'note': note});
  }

  /// Cambia el rol de otra cuenta.
  Future<void> changeUserRole(String userId, String role) async {
    await _client.rpc('set_user_role', params: {
      'target_user_id': userId,
      'new_role':       role,
    });
  }

  /// Conteos del panel de administración, en una sola llamada.
  Future<Map<String, int>> getStats() async {
    final data = await _client.rpc('admin_stats');
    final stats = Map<String, dynamic>.from(data as Map);

    return {
      for (final key in ['users', 'pets', 'shelters', 'donations', 'pending'])
        key: (stats[key] as num?)?.toInt() ?? 0,
    };
  }
}
