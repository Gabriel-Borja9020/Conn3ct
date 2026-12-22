import 'conversation_models.dart';

/// Cancela una suscripción en tiempo real.
typedef ConversationUnsubscribe = Future<void> Function();

/// Contrato de acceso a conversaciones, mensajes e interacciones.
abstract interface class ConversationRepository {
  Future<RecordsPage<ConversationRecord>> conversations(int page);

  /// Devuelve hasta [limit] mensajes en orden cronológico: los más recientes
  /// o, si se indica [before], los inmediatamente anteriores a ese mensaje.
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId, {
    MessageRecord? before,
    int limit = 30,
  });

  Future<List<MessageRecord>> pinnedMessages(String conversationId);

  /// Envía un mensaje. [messageId] lo elige el cliente: reintentar con el
  /// mismo identificador no crea un duplicado.
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content, {
    required String messageId,
  });

  /// Alterna la reacción [emoji] del usuario actual y devuelve el mapa final.
  Future<Map<String, List<String>>> toggleReaction(
    String messageId,
    String emoji,
  );

  /// Fija o deja de fijar [messageId] en su conversación.
  Future<void> setPinned(String messageId, bool pinned);

  /// Crea (o recupera) el contacto y la conversación directa con [userId].
  Future<ConversationRecord> requestConversation(String userId);

  /// Recibe los mensajes nuevos o modificados de [conversationId].
  Future<ConversationUnsubscribe> subscribeMessages(
    String conversationId,
    void Function(MessageRecord message) onMessage,
  );

  /// Avisa de cambios en las conversaciones del usuario.
  Future<ConversationUnsubscribe> subscribeConversations(
    void Function() onChanged,
  );
}
