import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/query_limits.dart';
import '../models/donation.dart';

class DonationService {
  DonationService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Id del usuario autenticado; lanza un error legible si no hay sesion.
  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('No hay una sesion activa');
    return id;
  }

  // Registrar donación
  Future<Donation> donate({
    required String shelterId,
    required double amount,
    String? message,
  }) async {
    final data = await _client.from('donations').insert({
      'user_id':    _userId,
      'shelter_id': shelterId,
      'amount':     amount,
      'message':    message,
      'currency':   'BOB',
      'status':     'declared',
    }).select().single();

    return Donation.fromJson(data);
  }

  // Historial de donaciones del usuario
  Future<List<Donation>> getMyDonations() async {
    final data = await _client
        .from('donations')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .limit(QueryLimits.userList);

    return (data as List)
        .map((e) => Donation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Total donado a un refugio
  Future<Map<String, dynamic>> getShelterTotals(String shelterId) async {
    final data = await _client
        .from('shelter_donation_totals')
        .select()
        .eq('shelter_id', shelterId)
        .maybeSingle();

    return data ??
        {'total_donations': 0, 'total_amount': 0.0};
  }
}
