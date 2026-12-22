import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/network/pocketbase_error_mapper.dart';
import '../../../core/network/pocketbase_provider.dart';

String _string(Object? value) => value is String ? value : '';

class ConversationRecord {
  const ConversationRecord(
    this.id,
    this.lastActivity, {
    this.peerId = '',
    this.peerPublicId = '',
    this.peerName = '',
    this.lastMessage = '',
  });

  final String id;
  final DateTime? lastActivity;
  final String peerId;
  final String peerPublicId;
  final String peerName;
  final String lastMessage;

  /// Nombre visible de la otra persona o identificador de la conversación.
  String get title => peerName.isNotEmpty ? peerName : 'Conversación $id';

  factory ConversationRecord.fromRecord(RecordModel record) =>
      ConversationRecord(
        record.id,
        DateTime.tryParse(record.get<String>('last_activity'))?.toLocal(),
      );

  factory ConversationRecord.fromJson(Map<String, dynamic> json) {
    final rawPeer = json['peer'];
    final peer = rawPeer is Map<String, dynamic> ? rawPeer : null;
    final rawLastMessage = json['last_message'];
    final lastMessage = rawLastMessage is Map<String, dynamic>
        ? rawLastMessage
        : null;
    return ConversationRecord(
      _string(json['id']),
      DateTime.tryParse(_string(json['last_activity']))?.toLocal(),
      peerId: _string(peer?['id']),
      peerPublicId: _string(peer?['public_id']),
      peerName: _string(peer?['display_name']),
      lastMessage: _string(lastMessage?['content']),
    );
  }
}

Map<String, List<String>> _parseReactions(Object? raw) {
  if (raw is! Map) {
    return const {};
  }
  final result = <String, List<String>>{};
  raw.forEach((key, value) {
    if (key is! String || key.isEmpty || value is! List) {
      return;
    }
    final users = value
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    if (users.isNotEmpty) {
      result[key] = users;
    }
  });
  return result;
}

DateTime? _parseDate(Object? value) {
  final raw = _string(value);
  return raw.isEmpty ? null : DateTime.tryParse(raw)?.toLocal();
}

class MessageRecord {
  const MessageRecord(
    this.id,
    this.senderId,
    this.content, {
    this.created,
    this.pinned = false,
    this.pinnedAt,
    this.reactions = const {},
  });

  final String id;
  final String senderId;
  final String content;
  final DateTime? created;
  final bool pinned;
  final DateTime? pinnedAt;

  /// Mapa emoji -> identificadores de usuarios que reaccionaron.
  final Map<String, List<String>> reactions;

  bool hasUserReaction(String emoji, String userId) {
    return (reactions[emoji] ?? const <String>[]).contains(userId);
  }

  factory MessageRecord.fromRecord(RecordModel record) => MessageRecord(
    record.id,
    record.get<String>('sender'),
    record.get<String>('content'),
    created: _parseDate(record.get<String>('created')),
    pinned: record.get<bool>('pinned', false),
    pinnedAt: _parseDate(record.get<String>('pinned_at')),
    reactions: _parseReactions(
      record.get<Map<String, dynamic>>('reactions', const {}),
    ),
  );

  factory MessageRecord.fromJson(Map<String, dynamic> json) => MessageRecord(
    _string(json['id']),
    _string(json['sender']),
    _string(json['content']),
    created: _parseDate(json['created']),
    pinned: json['pinned'] == true,
    pinnedAt: _parseDate(json['pinned_at']),
    reactions: _parseReactions(json['reactions']),
  );
}

class RecordsPage<T> {
  const RecordsPage(this.items, {required this.hasMore});

  final List<T> items;
  final bool hasMore;
}

/// Cancela una suscripción en tiempo real.
typedef ConversationUnsubscribe = Future<void> Function();

abstract interface class ConversationRepository {
  Future<RecordsPage<ConversationRecord>> conversations(int page);
  Future<RecordsPage<MessageRecord>> messages(String conversationId, int page);
  Future<RecordsPage<MessageRecord>> pinnedMessages(String conversationId);
  Future<MessageRecord> sendMessage(String conversationId, String content);

  /// Alterna la reacción [emoji] del usuario actual en [messageId].
  Future<void> toggleReaction(String messageId, String emoji);

  /// Fija o deja de fijar [messageId] en su conversación.
  Future<void> setPinned(String messageId, bool pinned);

  /// Crea (o recupera) el contacto y la conversación directa con [userId].
  Future<ConversationRecord> requestConversation(String userId);

  /// Recibe los mensajes nuevos de [conversationId] en tiempo real.
  Future<ConversationUnsubscribe> subscribeMessages(
    String conversationId,
    void Function(MessageRecord message) onMessage,
  );

  /// Recibe cambios en las conversaciones del usuario en tiempo real.
  Future<ConversationUnsubscribe> subscribeConversations(
    void Function() onChanged,
  );
}

class PocketBaseConversationRepository implements ConversationRepository {
  const PocketBaseConversationRepository(this._client);

  final PocketBase _client;

  @override
  Future<RecordsPage<ConversationRecord>> conversations(int page) async {
    try {
      final response = await _client.send<Map<String, dynamic>>(
        '/api/seraph/conversations',
        method: 'GET',
        query: {'page': '$page'},
      );
      final rawItems = response['items'];
      final items = rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(ConversationRecord.fromJson)
                .toList(growable: false)
          : const <ConversationRecord>[];
      if (items.any((item) => item.id.isEmpty)) {
        throw const UnexpectedError();
      }
      return RecordsPage(items, hasMore: response['has_more'] == true);
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId,
    int page,
  ) async {
    try {
      final result = await _client
          .collection('messages')
          .getList(
            page: page,
            perPage: 50,
            filter: _client.filter('conversation = {:id}', {
              'id': conversationId,
            }),
            sort: '-created,-id',
            fields: 'id,sender,content,created,pinned,pinned_at,reactions',
          );
      return RecordsPage(
        result.items.map(MessageRecord.fromRecord).toList(),
        hasMore: result.page < result.totalPages,
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<RecordsPage<MessageRecord>> pinnedMessages(
    String conversationId,
  ) async {
    try {
      final result = await _client
          .collection('messages')
          .getList(
            page: 1,
            perPage: 50,
            filter: _client.filter('conversation = {:id} && pinned = true', {
              'id': conversationId,
            }),
            sort: '-pinned_at,-created,-id',
            fields: 'id,sender,content,created,pinned,pinned_at,reactions',
          );
      return RecordsPage(
        result.items.map(MessageRecord.fromRecord).toList(growable: false),
        hasMore: result.page < result.totalPages,
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<void> toggleReaction(String messageId, String emoji) async {
    try {
      await _client.send<Map<String, dynamic>>(
        '/api/seraph/messages/${Uri.encodeComponent(messageId)}/reactions',
        method: 'POST',
        body: {'emoji': emoji},
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<void> setPinned(String messageId, bool pinned) async {
    try {
      await _client.send<Map<String, dynamic>>(
        '/api/seraph/messages/${Uri.encodeComponent(messageId)}/pin',
        method: 'POST',
        body: {'pinned': pinned},
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content,
  ) async {
    try {
      final response = await _client.send<Map<String, dynamic>>(
        '/api/seraph/messages/send',
        method: 'POST',
        body: {'conversation_id': conversationId, 'content': content},
      );
      final message = MessageRecord.fromJson(response);
      if (message.id.isEmpty) {
        throw const UnexpectedError();
      }
      return message;
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<ConversationRecord> requestConversation(String userId) async {
    try {
      final response = await _client.send<Map<String, dynamic>>(
        '/api/seraph/contacts/request',
        method: 'POST',
        body: {'user_id': userId},
      );
      final conversationId = _string(response['conversation_id']);
      if (conversationId.isEmpty) {
        throw const UnexpectedError();
      }
      final rawPeer = response['peer'];
      final peer = rawPeer is Map<String, dynamic> ? rawPeer : null;
      return ConversationRecord(
        conversationId,
        null,
        peerId: _string(peer?['id']),
        peerPublicId: _string(peer?['public_id']),
        peerName: _string(peer?['display_name']),
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<ConversationUnsubscribe> subscribeMessages(
    String conversationId,
    void Function(MessageRecord message) onMessage,
  ) async {
    try {
      return await _client.collection('messages').subscribe(
        '*',
        (event) {
          if (event.action != 'create' && event.action != 'update') {
            return;
          }
          final record = event.record;
          if (record == null) {
            return;
          }
          if (record.getStringValue('conversation') != conversationId) {
            return;
          }
          onMessage(MessageRecord.fromRecord(record));
        },
        filter: _client.filter('conversation = {:id}', {'id': conversationId}),
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<ConversationUnsubscribe> subscribeConversations(
    void Function() onChanged,
  ) async {
    try {
      return await _client.collection('conversations').subscribe('*', (event) {
        final record = event.record;
        if (record == null) {
          return;
        }
        final currentUserId = _client.authStore.record?.id ?? '';
        if (currentUserId.isNotEmpty) {
          final participants = record.getListValue<String>('participants');
          if (!participants.contains(currentUserId)) {
            return;
          }
        }
        onChanged();
      });
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }
}

final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return PocketBaseConversationRepository(ref.watch(pocketBaseProvider));
});
