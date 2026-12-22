import 'package:seraph_conn3ct/features/conversations/domain/conversation_models.dart';
import 'package:seraph_conn3ct/features/conversations/domain/conversation_repository.dart';

/// Repositorio de conversaciones en memoria con paginación y eventos.
class FakeConversationRepository implements ConversationRepository {
  FakeConversationRepository({
    List<ConversationRecord> conversations = const [],
    List<MessageRecord> messages = const [],
    this.currentUserId = 'user_a',
  }) : conversationItems = [...conversations],
       stored = [...messages];

  final List<ConversationRecord> conversationItems;
  final List<MessageRecord> stored;
  final String currentUserId;

  /// Error que devuelven todas las operaciones mientras no sea `null`.
  Object? error;
  int conversationsPerPage = 20;
  final messageRequests = <({String conversationId, String? before})>[];
  final sent = <({String id, String conversationId, String content})>[];
  final requested = <String>[];
  final toggles = <(String, String)>[];
  final pins = <(String, bool)>[];

  void Function(MessageRecord message)? onMessage;
  void Function()? onConversationsChanged;

  void _check() {
    final failure = error;
    if (failure != null) {
      throw failure;
    }
  }

  void _replace(MessageRecord message) {
    final index = stored.indexWhere((item) => item.id == message.id);
    index == -1 ? stored.add(message) : stored[index] = message;
  }

  /// Simula un mensaje creado o modificado por otra persona.
  void receive(MessageRecord message, {bool notify = true}) {
    _replace(message);
    if (notify) {
      onMessage?.call(message);
    }
  }

  void addConversation(ConversationRecord conversation) {
    conversationItems.insert(0, conversation);
    onConversationsChanged?.call();
  }

  @override
  Future<RecordsPage<ConversationRecord>> conversations(int page) async {
    _check();
    final start = (page - 1) * conversationsPerPage;
    final rest = conversationItems.skip(start);
    return RecordsPage(
      rest.take(conversationsPerPage).toList(),
      hasMore: rest.length > conversationsPerPage,
    );
  }

  @override
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId, {
    MessageRecord? before,
    int limit = 30,
  }) async {
    messageRequests.add((conversationId: conversationId, before: before?.id));
    _check();
    final items =
        stored
            .where(
              (item) =>
                  before == null || MessageRecord.compare(item, before) < 0,
            )
            .toList()
          ..sort(MessageRecord.compare);
    final skipped = items.length > limit ? items.length - limit : 0;
    return RecordsPage(items.sublist(skipped), hasMore: skipped > 0);
  }

  @override
  Future<List<MessageRecord>> pinnedMessages(String conversationId) async {
    _check();
    return stored.where((item) => item.pinned).toList();
  }

  @override
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content, {
    required String messageId,
  }) async {
    sent.add((id: messageId, conversationId: conversationId, content: content));
    _check();
    final message = MessageRecord(
      messageId,
      currentUserId,
      content,
      created: DateTime.now(),
    );
    _replace(message);
    return message;
  }

  @override
  Future<Map<String, List<String>>> toggleReaction(
    String messageId,
    String emoji,
  ) async {
    toggles.add((messageId, emoji));
    _check();
    final message = stored.firstWhere((item) => item.id == messageId);
    final updated = message.withReaction(
      emoji,
      currentUserId,
      !message.hasUserReaction(emoji, currentUserId),
    );
    _replace(updated);
    return updated.reactions;
  }

  @override
  Future<void> setPinned(String messageId, bool pinned) async {
    pins.add((messageId, pinned));
    _check();
    _replace(
      stored.firstWhere((item) => item.id == messageId).withPinned(pinned),
    );
  }

  @override
  Future<ConversationRecord> requestConversation(String userId) async {
    _check();
    requested.add(userId);
    final conversation = ConversationRecord(
      'c_requested',
      null,
      peerId: userId,
      peerPublicId: 'ana_1',
      peerName: 'Ana 1',
    );
    conversationItems.insert(0, conversation);
    return conversation;
  }

  @override
  Future<ConversationUnsubscribe> subscribeMessages(
    String conversationId,
    void Function(MessageRecord message) onMessage,
  ) async {
    this.onMessage = onMessage;
    return () async {
      if (this.onMessage == onMessage) {
        this.onMessage = null;
      }
    };
  }

  @override
  Future<ConversationUnsubscribe> subscribeConversations(
    void Function() onChanged,
  ) async {
    onConversationsChanged = onChanged;
    return () async {
      if (onConversationsChanged == onChanged) {
        onConversationsChanged = null;
      }
    };
  }
}
