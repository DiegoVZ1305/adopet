import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/query_limits.dart';
import '../models/message.dart';

class ChatService {
  ChatService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Id del usuario autenticado; lanza un error legible si no hay sesion.
  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('No hay una sesion activa');
    return id;
  }

  // Obtener o crear un chat con un refugio
  Future<String> getOrCreateChat(String shelterId) async {
    // Buscar chat existente
    final existing = await _client
        .from('chats')
        .select('id')
        .eq('user_id', _userId)
        .eq('shelter_id', shelterId)
        .maybeSingle();

    if (existing != null) return existing['id'] as String;

    // Crear nuevo chat
    try {
      final created = await _client.from('chats').insert({
        'user_id': _userId,
        'shelter_id': shelterId,
      }).select('id').single();

      return created['id'] as String;
    } on PostgrestException catch (e) {
      // 23505: otra pestaña lo creo entre la consulta y el insert.
      // El indice unico chats_user_shelter_key evita el duplicado; aqui
      // basta con releer el que gano la carrera.
      if (e.code != '23505') rethrow;
      final ganador = await _client
          .from('chats')
          .select('id')
          .eq('user_id', _userId)
          .eq('shelter_id', shelterId)
          .single();
      return ganador['id'] as String;
    }
  }

  // Adoptante: sus chats con refugios (dos pasos para evitar FK ambigua)
  Future<List<Map<String, dynamic>>> getMyChats() async {
    final raw = List<Map<String, dynamic>>.from(
      await _client
          .from('chats')
          .select('id, shelter_id, created_at, messages(content, created_at, is_read, sender_id)')
          .eq('user_id', _userId)
          .order('created_at', ascending: false)
          .limit(QueryLimits.userList) as List,
    );

    if (raw.isEmpty) return [];

    final shelterIds =
        raw.map((c) => c['shelter_id'] as String).toSet().toList();
    final shelters = List<Map<String, dynamic>>.from(
      await _client
          .from('shelters')
          .select('id, name, address')
          .inFilter('id', shelterIds) as List,
    );
    final shelterMap = {for (final s in shelters) s['id'] as String: s};

    return raw.map((c) {
      final copy = Map<String, dynamic>.from(c);
      copy['shelters'] = shelterMap[c['shelter_id'] as String];
      return copy;
    }).toList();
  }

  // Refugio: chats recibidos de adoptantes
  Future<List<Map<String, dynamic>>> getShelterChats() async {
    final shelter = await _client
        .from('shelters')
        .select('id')
        .eq('user_id', _userId)
        .maybeSingle();

    if (shelter == null) return [];

    // Paso 1: chats con mensajes (sin join a profiles para evitar FK ambigua)
    final chats = List<Map<String, dynamic>>.from(
      await _client
          .from('chats')
          .select('id, user_id, created_at, messages(content, created_at, is_read, sender_id)')
          .eq('shelter_id', shelter['id'] as String)
          .order('created_at', ascending: false)
          .limit(QueryLimits.userList) as List,
    );

    if (chats.isEmpty) return [];

    // Paso 2: perfiles de los adoptantes
    final userIds = chats.map((c) => c['user_id'] as String).toSet().toList();
    final profiles = List<Map<String, dynamic>>.from(
      await _client
          .from('profiles')
          .select('id, full_name, avatar_url')
          .inFilter('id', userIds) as List,
    );
    final profileMap = {for (final p in profiles) p['id'] as String: p};

    // Combinar
    return chats.map((c) {
      final result = Map<String, dynamic>.from(c);
      result['profiles'] = profileMap[c['user_id'] as String];
      return result;
    }).toList();
  }

  // Obtener mensajes de un chat
  Future<List<Message>> getMessages(String chatId) async {
    final data = await _client
        .from('messages')
        .select()
        .eq('chat_id', chatId)
        .order('created_at', ascending: true)
        .limit(QueryLimits.messages);

    return (data as List)
        .map((e) => Message.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Enviar mensaje
  Future<void> sendMessage(String chatId, String content) async {
    await _client.from('messages').insert({
      'chat_id':   chatId,
      'sender_id': _userId,
      'content':   content,
    });
  }

  // Marca como leídos todos los mensajes recibidos (no míos) en el chat
  Future<void> markMessagesAsRead(String chatId) async {
    try {
      await _client
          .from('messages')
          .update({'is_read': true})
          .eq('chat_id', chatId)
          .eq('is_read', false)
          .neq('sender_id', _userId);
    } catch (_) {
      // Fallo silencioso: no impide el funcionamiento del chat
    }
  }

  RealtimeChannel subscribeToMessageUpdates(
    String chatId,
    void Function(String messageId, bool isRead) onUpdate,
  ) {
    return _client
        .channel('msg_reads:$chatId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'chat_id',
            value: chatId,
          ),
          callback: (payload) {
            final id     = payload.newRecord['id']      as String?;
            final isRead = payload.newRecord['is_read'] as bool? ?? false;
            if (id != null) onUpdate(id, isRead);
          },
        )
        .subscribe();
  }

  // Suscripción en tiempo real a nuevos mensajes de UN chat
  RealtimeChannel subscribeToMessages(
    String chatId,
    void Function(Message) onMessage,
  ) {
    return _client
        .channel('messages:$chatId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'chat_id',
            value: chatId,
          ),
          callback: (payload) {
            final msg = Message.fromJson(
                Map<String, dynamic>.from(payload.newRecord));
            onMessage(msg);
          },
        )
        .subscribe();
  }

  RealtimeChannel subscribeToIncomingMessages(
    void Function() onIncoming,
  ) {
    final myId = _userId;
    return _client
        .channel('inbox:$myId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final senderId =
                payload.newRecord['sender_id'] as String?;
            // Solo notificar si el mensaje es de otra persona
            if (senderId != null && senderId != myId) {
              onIncoming();
            }
          },
        )
        .subscribe();
  }

  RealtimeChannel subscribeToAdoptionStatus(
    void Function(String requestId, String newStatus) onStatusChange,
  ) {
    final myId = _userId;
    return _client
        .channel('adoptions:$myId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'adoption_requests',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: myId,
          ),
          callback: (payload) {
            final id     = payload.newRecord['id']     as String?;
            final status = payload.newRecord['status'] as String?;
            if (id != null && status != null) {
              onStatusChange(id, status);
            }
          },
        )
        .subscribe();
  }

  RealtimeChannel subscribeToMeetingStatus(
    void Function(String meetingId, String newStatus) onStatusChange,
  ) {
    final myId = _userId;
    return _client
        .channel('meetings:$myId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'meetings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: myId,
          ),
          callback: (payload) {
            final id     = payload.newRecord['id']     as String?;
            final status = payload.newRecord['status'] as String?;
            if (id != null && status != null) {
              onStatusChange(id, status);
            }
          },
        )
        .subscribe();
  }

  /// Cierra el canal y lo saca del cliente.
  ///
  /// Con unsubscribe() a secas el canal deja de recibir, pero sigue
  /// registrado en el cliente y se acumulan al entrar y salir de las
  /// pantallas. removeChannel() lo quita de la lista.
  void closeChannel(RealtimeChannel? channel) {
    if (channel == null) return;
    _client.removeChannel(channel);
  }
}
