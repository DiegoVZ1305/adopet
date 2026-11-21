import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/auth_errors.dart';

/// Fallo de autenticacion con el mensaje ya traducido al español.
class AuthFailure implements Exception {
  final String message;

  /// Codigo de Supabase, util para distinguir casos en los logs.
  final String? code;

  const AuthFailure(this.message, {this.code});

  @override
  String toString() => 'AuthFailure($code): $message';
}

/// Entrar, registrarse y salir.
///
/// Antes esto vivia dentro de las pantallas de login y registro, asi que la
/// traduccion de errores estaba pegada a los widgets y no se podia probar.
class AuthService {
  AuthService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;
  String? get currentEmail => currentUser?.email;

  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _client.auth.signInWithPassword(
            email: email,
            password: password,
          ));

  /// Registra la cuenta y devuelve `true` si ya quedo con sesion abierta.
  ///
  /// Sin sesion significa que el proyecto tiene activada la confirmacion de
  /// correo: hay que pasar por el enlace antes de poder entrar.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final res = await _guard(() => _client.auth.signUp(
          email: email,
          password: password,
          data: {'full_name': fullName},
        ));

    final user = res.user;
    if (user == null) {
      throw const AuthFailure('No se pudo crear la cuenta. Intenta de nuevo.');
    }
    if (res.session == null) return false;

    // RPC con SECURITY DEFINER: crea el perfil sin chocar con el RLS.
    await _client.rpc('create_user_profile', params: {
      'p_id':        user.id,
      'p_full_name': fullName,
      'p_email':     email,
    });
    return true;
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Convierte cualquier fallo en un [AuthFailure] ya traducido.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException catch (e) {
      throw AuthFailure(
        translateAuthError(e.message, code: e.code),
        code: e.code,
      );
    } catch (e) {
      throw AuthFailure('Error inesperado. Intenta de nuevo.', code: '$e');
    }
  }
}
