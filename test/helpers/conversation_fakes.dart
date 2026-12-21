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
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content,
  ) async {
    return MessageRecord('m_sent', 'user_a', content);
  }
}
