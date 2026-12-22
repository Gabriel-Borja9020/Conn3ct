import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/app/app.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository.dart';

class FakeConversations implements ConversationRepository {
  bool fail = false;
  final requestedMessages = <String>[];
  final sent = <(String, String)>[];

  @override
  Future<RecordsPage<ConversationRecord>> conversations(int page) async {
    if (fail) throw Exception('Sin conexión');
    return RecordsPage([
      ConversationRecord('c$page', null),
    ], hasMore: page == 1);
  }

  @override
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId,
    int page,
  ) async {
    requestedMessages.add(conversationId);
    return RecordsPage([
      MessageRecord('m$page', 'u1', 'Texto $page'),
    ], hasMore: false);
  }

  @override
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content,
  ) async {
    sent.add((conversationId, content));
    return MessageRecord('m_sent', 'u1', content);
  }

  @override
  Future<ConversationRecord> requestConversation(String userId) async {
    return ConversationRecord('c_new', null, peerId: userId);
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

class _NamedConversationRepository implements ConversationRepository {
  final sent = <(String, String)>[];
  final _messages = <MessageRecord>[];
  final _conversations = <ConversationRecord>[
    const ConversationRecord(
      'c1',
      null,
      peerId: 'u1',
      peerPublicId: 'ana',
      peerName: 'Ana Invitadora',
    ),
  ];
  void Function(MessageRecord message)? onMessage;
  void Function()? onConversationsChanged;

  void emitIncomingMessage(MessageRecord message) {
    _messages.add(message);
    onMessage?.call(message);
  }

  void addConversation(ConversationRecord conversation) {
    _conversations.add(conversation);
    onConversationsChanged?.call();
  }

  @override
  Future<RecordsPage<ConversationRecord>> conversations(int page) async {
    return RecordsPage(List.of(_conversations), hasMore: false);
  }

  @override
  Future<RecordsPage<MessageRecord>> messages(
    String conversationId,
    int page,
  ) async {
    return RecordsPage(List.of(_messages), hasMore: false);
  }

  @override
  Future<MessageRecord> sendMessage(
    String conversationId,
    String content,
  ) async {
    sent.add((conversationId, content));
    final message = MessageRecord('m${_messages.length + 1}', 'u1', content);
    _messages.add(message);
    return message;
  }

  @override
  Future<ConversationRecord> requestConversation(String userId) async {
    return ConversationRecord('c_requested', null, peerId: userId);
  }

  @override
  Future<ConversationUnsubscribe> subscribeMessages(
    String conversationId,
    void Function(MessageRecord message) onMessage,
  ) async {
    this.onMessage = onMessage;
    return () async {
      this.onMessage = null;
    };
  }

  @override
  Future<ConversationUnsubscribe> subscribeConversations(
    void Function() onChanged,
  ) async {
    onConversationsChanged = onChanged;
    return () async {
      onConversationsChanged = null;
    };
  }
}

void main() {
  test('Convierte los campos usados por la vista', () {
    final conversation = ConversationRecord.fromRecord(
      RecordModel({'id': 'c1', 'last_activity': ''}),
    );
    final message = MessageRecord.fromRecord(
      RecordModel({'id': 'm1', 'sender': 'u1', 'content': 'Hola'}),
    );
    expect(conversation.id, 'c1');
    expect(conversation.lastActivity, isNull);
    expect(message.content, 'Hola');
    expect(message.senderId, 'u1');
  });

  testWidgets('Carga páginas y abre el historial de la conversación elegida', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = FakeConversations();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          conversationRepositoryProvider.overrideWithValue(repository),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir conversaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Conversación c1'), findsOneWidget);
    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conversación c2'));
    await tester.pumpAndSettle();
    expect(find.text('Texto 1'), findsOneWidget);
    expect(repository.requestedMessages, ['c2']);
  });

  testWidgets('Muestra el nombre del contacto y permite enviar un mensaje', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _NamedConversationRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          conversationRepositoryProvider.overrideWithValue(repository),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir conversaciones'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Invitadora'), findsOneWidget);
    await tester.tap(find.text('Ana Invitadora'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('message-composer')),
      'Hola, gracias por invitarme',
    );
    await tester.tap(find.byKey(const ValueKey('send-message-button')));
    await tester.pumpAndSettle();

    expect(repository.sent, [('c1', 'Hola, gracias por invitarme')]);
    expect(find.text('Hola, gracias por invitarme'), findsOneWidget);
  });

  testWidgets('Muestra mensajes y conversaciones nuevas en tiempo real', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _NamedConversationRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          conversationRepositoryProvider.overrideWithValue(repository),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir conversaciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Invitadora'));
    await tester.pumpAndSettle();

    expect(repository.onMessage, isNotNull);
    expect(repository.onConversationsChanged, isNotNull);
    repository.emitIncomingMessage(
      const MessageRecord('m_live', 'u1', 'Mensaje en vivo'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mensaje en vivo'), findsOneWidget);

    repository.addConversation(
      const ConversationRecord(
        'c2',
        null,
        peerId: 'u2',
        peerPublicId: 'luis',
        peerName: 'Luis Nuevo',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Luis Nuevo'), findsOneWidget);
  });

  testWidgets('Permite reintentar cuando falla la carga', (tester) async {
    final repository = FakeConversations()..fail = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          conversationRepositoryProvider.overrideWithValue(repository),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir conversaciones'));
    await tester.pumpAndSettle();
    expect(find.text('No se pudieron cargar los datos.'), findsOneWidget);
    repository.fail = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Conversación c1'), findsOneWidget);
  });
}
