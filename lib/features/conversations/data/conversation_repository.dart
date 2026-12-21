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

class MessageRecord {
  const MessageRecord(this.id, this.senderId, this.content);

  final String id;
  final String senderId;
  final String content;

  factory MessageRecord.fromRecord(RecordModel record) => MessageRecord(
    record.id,
    record.get<String>('sender'),
    record.get<String>('content'),
  );

  factory MessageRecord.fromJson(Map<String, dynamic> json) => MessageRecord(
    _string(json['id']),
    _string(json['sender']),
    _string(json['content']),
  );
}

class RecordsPage<T> {
  const RecordsPage(this.items, {required this.hasMore});

  final List<T> items;
  final bool hasMore;
}

abstract interface class ConversationRepository {
  Future<RecordsPage<ConversationRecord>> conversations(int page);
  Future<RecordsPage<MessageRecord>> messages(String conversationId, int page);
  Future<MessageRecord> sendMessage(String conversationId, String content);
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
            fields: 'id,sender,content',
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
}

final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return PocketBaseConversationRepository(ref.watch(pocketBaseProvider));
});
