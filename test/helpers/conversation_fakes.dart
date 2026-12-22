import 'package:seraph_conn3ct/features/conversations/data/conversation_repository.dart';

/// Repositorio de conversaciones vacío para pruebas de navegación.
class EmptyConversationRepository implements ConversationRepository {
  const EmptyConversationRepository();

  @override
  Future<RecordsPage<ConversationRecord>> conversations(int page) async {
    return const RecordsPage<ConversationRecord>([], hasMore: false);
  }

  @override
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId,
    int page,
  ) async {
    return const RecordsPage<MessageRecord>([], hasMore: false);
  }

  @override
  Future<RecordsPage<MessageRecord>> pinnedMessages(
    String conversationId,
  ) async {
    return const RecordsPage<MessageRecord>([], hasMore: false);
  }

  @override
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content,
  ) async {
    return MessageRecord('m_sent', 'user_a', content);
  }

  @override
  Future<void> toggleReaction(String messageId, String emoji) async {}

  @override
  Future<void> setPinned(String messageId, bool pinned) async {}

  @override
  Future<ConversationRecord> requestConversation(String userId) async {
    return ConversationRecord('c_requested', null, peerId: userId);
  }

  @override
  Future<ConversationUnsubscribe> subscribeMessages(
    String conversationId,
    void Function(MessageRecord message) onMessage,
  ) async {
    return () async {};
  }

  @override
  Future<ConversationUnsubscribe> subscribeConversations(
    void Function() onChanged,
  ) async {
    return () async {};
  }
}
