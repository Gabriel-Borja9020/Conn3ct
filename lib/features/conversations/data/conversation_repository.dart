import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../core/network/pocketbase_provider.dart';

class ConversationRecord {
  const ConversationRecord(this.id, this.lastActivity);

  final String id;
  final DateTime? lastActivity;

  factory ConversationRecord.fromRecord(RecordModel record) =>
      ConversationRecord(
        record.id,
        DateTime.tryParse(record.get<String>('last_activity'))?.toLocal(),
      );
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
}

class RecordsPage<T> {
  const RecordsPage(this.items, {required this.hasMore});

  final List<T> items;
  final bool hasMore;
}

abstract interface class ConversationRepository {
  Future<RecordsPage<ConversationRecord>> conversations(int page);
  Future<RecordsPage<MessageRecord>> messages(String conversationId, int page);
}

class PocketBaseConversationRepository implements ConversationRepository {
  const PocketBaseConversationRepository(this._client);

  final PocketBase _client;

  @override
  Future<RecordsPage<ConversationRecord>> conversations(int page) async {
    final result = await _client
        .collection('conversations')
        .getList(
          page: page,
          perPage: 20,
          sort: '-last_activity,-id',
          fields: 'id,last_activity',
        );
    return RecordsPage(
      result.items.map(ConversationRecord.fromRecord).toList(),
      hasMore: result.page < result.totalPages,
    );
  }

  @override
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId,
    int page,
  ) async {
    final result = await _client
        .collection('messages')
        .getList(
          page: page,
          perPage: 50,
          filter: _client.filter('conversation = {:id}', {
            'id': conversationId,
          }),
          sort: '-id',
          fields: 'id,sender,content',
        );
    return RecordsPage(
      result.items.map(MessageRecord.fromRecord).toList(),
      hasMore: result.page < result.totalPages,
    );
  }
}

final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return PocketBaseConversationRepository(ref.watch(pocketBaseProvider));
});
