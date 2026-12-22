import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/network/avatar_url.dart';
import '../../../core/network/pocketbase_error_mapper.dart';
import '../domain/conversation_models.dart';
import '../domain/conversation_repository.dart';

const _messageFields = 'id,sender,content,created,pinned,pinned_at,reactions';

String _string(Object? value) => value is String ? value : '';

class PocketBaseConversationRepository implements ConversationRepository {
  const PocketBaseConversationRepository(this._client);

  final PocketBase _client;

  @override
  Future<RecordsPage<ConversationRecord>> conversations(int page) =>
      _guard(() async {
        final response = await _client.send<Map<String, dynamic>>(
          '/api/seraph/conversations',
          query: {'page': '$page'},
        );
        final rawItems = response['items'];
        final items = [
          if (rawItems is List)
            for (final item in rawItems.whereType<Map<String, dynamic>>())
              _conversation(
                _string(item['id']),
                item['peer'],
                lastActivity: DateTime.tryParse(_string(item['last_activity'])),
                lastMessage: item['last_message'],
              ),
        ];
        return RecordsPage(items, hasMore: response['has_more'] == true);
      });

  @override
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId, {
    MessageRecord? before,
    int limit = 30,
  }) => _guard(() async {
    final created = before?.created;
    final filter = before == null || created == null
        ? _client.filter('conversation = {:id}', {'id': conversationId})
        : _client.filter(
            'conversation = {:id} && (created < {:created} || '
            '(created = {:created} && id < {:before}))',
            {'id': conversationId, 'created': created, 'before': before.id},
          );
    final result = await _client
        .collection('messages')
        .getList(
          // Un registro adicional indica si quedan mensajes anteriores.
          perPage: limit + 1,
          skipTotal: true,
          filter: filter,
          sort: '-created,-id',
          fields: _messageFields,
        );
    final items = result.items.take(limit).map(_message).toList();
    return RecordsPage(
      items.reversed.toList(growable: false),
      hasMore: result.items.length > limit,
    );
  });

  @override
  Future<List<MessageRecord>> pinnedMessages(String conversationId) =>
      _guard(() async {
        final result = await _client
            .collection('messages')
            .getList(
              perPage: 50,
              skipTotal: true,
              filter: _client.filter('conversation = {:id} && pinned = true', {
                'id': conversationId,
              }),
              sort: '-pinned_at,-created,-id',
              fields: _messageFields,
            );
        return result.items.map(_message).toList(growable: false);
      });

  @override
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content, {
    required String messageId,
  }) => _guard(() async {
    final response = await _client.send<Map<String, dynamic>>(
      '/api/seraph/messages/send',
      method: 'POST',
      body: {
        'id': messageId,
        'conversation_id': conversationId,
        'content': content,
      },
    );
    final message = MessageRecord.fromJson(response);
    if (message.id.isEmpty) {
      throw const UnexpectedError();
    }
    return message;
  });

  @override
  Future<Map<String, List<String>>> toggleReaction(
    String messageId,
    String emoji,
  ) => _guard(() async {
    final response = await _client.send<Map<String, dynamic>>(
      '/api/seraph/messages/${Uri.encodeComponent(messageId)}/reactions',
      method: 'POST',
      body: {'emoji': emoji},
    );
    return MessageRecord.parseReactions(response['reactions']);
  });

  @override
  Future<void> setPinned(String messageId, bool pinned) => _guard(
    () => _client.send<Map<String, dynamic>>(
      '/api/seraph/messages/${Uri.encodeComponent(messageId)}/pin',
      method: 'POST',
      body: {'pinned': pinned},
    ),
  );

  @override
  Future<ConversationRecord> requestConversation(String userId) =>
      _guard(() async {
        final response = await _client.send<Map<String, dynamic>>(
          '/api/seraph/contacts/request',
          method: 'POST',
          body: {'user_id': userId},
        );
        return _conversation(
          _string(response['conversation_id']),
          response['peer'],
        );
      });

  @override
  Future<ConversationUnsubscribe> subscribeMessages(
    String conversationId,
    void Function(MessageRecord message) onMessage,
  ) => _guard(
    () => _client.collection('messages').subscribe('*', (event) {
      final record = event.record;
      if (record == null ||
          (event.action != 'create' && event.action != 'update') ||
          record.getStringValue('conversation') != conversationId) {
        return;
      }
      onMessage(_message(record));
    }, filter: _client.filter('conversation = {:id}', {'id': conversationId})),
  );

  @override
  Future<ConversationUnsubscribe> subscribeConversations(
    void Function() onChanged,
  ) => _guard(
    // Las reglas de la colección solo entregan conversaciones propias.
    () =>
        _client.collection('conversations').subscribe('*', (_) => onChanged()),
  );

  ConversationRecord _conversation(
    String id,
    Object? rawPeer, {
    DateTime? lastActivity,
    Object? lastMessage,
  }) {
    if (id.isEmpty) {
      throw const UnexpectedError();
    }
    final peer = rawPeer is Map ? rawPeer : const <String, dynamic>{};
    final peerId = _string(peer['id']);
    return ConversationRecord(
      id,
      lastActivity?.toLocal(),
      peerId: peerId,
      peerPublicId: _string(peer['public_id']),
      peerName: _string(peer['display_name']),
      peerAvatarUrl: avatarUrl(_client, peerId, _string(peer['avatar'])),
      lastMessage: lastMessage is Map ? _string(lastMessage['content']) : '',
    );
  }

  MessageRecord _message(RecordModel record) =>
      MessageRecord.fromJson(record.toJson());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }
}
