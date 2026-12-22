import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/conversations/domain/conversation_models.dart';
import 'package:seraph_conn3ct/features/conversations/presentation/chat_controller.dart';
import 'package:seraph_conn3ct/features/presence/domain/user_presence.dart';
import 'package:seraph_conn3ct/features/presence/presentation/connection_controller.dart';

import 'helpers/app_harness.dart';
import 'helpers/conversation_fakes.dart';
import 'helpers/presence_fakes.dart';

const _ana = ConversationRecord(
  'c1',
  null,
  peerId: 'user_b',
  peerPublicId: 'ana',
  peerName: 'Ana Invitadora',
);

final _start = DateTime(2025, 12, 20, 9);

MessageRecord _message(
  int index, {
  String sender = 'user_b',
  bool pinned = false,
  Map<String, List<String>> reactions = const {},
}) => MessageRecord(
  'm${index.toString().padLeft(3, '0')}',
  sender,
  'Texto $index',
  created: _start.add(Duration(minutes: index)),
  pinned: pinned,
  pinnedAt: pinned ? _start : null,
  reactions: reactions,
);

void main() {
  FakeConversationRepository chatWith(Iterable<MessageRecord> messages) =>
      FakeConversationRepository(
        conversations: [_ana],
        messages: messages.toList(),
      );

  Future<void> openChat(
    WidgetTester tester,
    FakeConversationRepository repository, {
    FakePresenceRepository? presence,
  }) async {
    await openConversations(
      tester,
      conversations: repository,
      presence: presence,
    );
    await tester.tap(find.text('Ana Invitadora'));
    await tester.pumpAndSettle();
  }

  Finder history() => find.byType(ListView).last;

  testWidgets('Pagina la lista y abre la conversación elegida', (tester) async {
    final repository = FakeConversationRepository(
      conversations: const [
        ConversationRecord('c1', null),
        ConversationRecord('c2', null),
      ],
      messages: [_message(1)],
    )..conversationsPerPage = 1;
    await openConversations(
      tester,
      conversations: repository,
      size: const Size(390, 800),
    );
    expect(find.text('Conversación c1'), findsOneWidget);
    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conversación c2'));
    await tester.pumpAndSettle();
    expect(find.text('Texto 1'), findsOneWidget);
    expect(repository.messageRequests.map((item) => item.conversationId), [
      'c2',
    ]);
    await tester.tap(find.byTooltip('Conversaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Conversación c1'), findsOneWidget);
  });

  testWidgets('Muestra los mensajes en orden, con fecha y hora', (
    tester,
  ) async {
    await openChat(tester, chatWith([_message(2), _message(1)]));
    expect(find.text('20/12/2025'), findsOneWidget);
    expect(find.text('09:01'), findsOneWidget);
    expect(find.text('09:02'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Texto 1')).dy,
      lessThan(tester.getTopLeft(find.text('Texto 2')).dy),
    );
  });

  testWidgets('Carga el historial anterior al desplazarse', (tester) async {
    final repository = chatWith([for (var i = 1; i <= 70; i++) _message(i)]);
    await openChat(tester, repository);
    expect(find.text('Texto 70'), findsOneWidget);
    expect(repository.messageRequests, hasLength(1));

    for (var i = 0; i < 12; i++) {
      await tester.drag(history(), const Offset(0, 900));
      await tester.pumpAndSettle();
    }
    expect(find.text('Texto 1'), findsOneWidget);
    expect(repository.messageRequests.map((item) => item.before), [
      null,
      'm041',
      'm011',
    ]);
  });

  testWidgets('Envía un mensaje y limpia el campo', (tester) async {
    final repository = chatWith([]);
    await openChat(tester, repository);
    await tester.enterText(
      find.byKey(const ValueKey('message-composer')),
      ' Hola, gracias por invitarme ',
    );
    await tester.tap(find.byKey(const ValueKey('send-message-button')));
    await tester.pumpAndSettle();
    expect(repository.sent.single.content, 'Hola, gracias por invitarme');
    expect(repository.sent.single.id, matches(RegExp(r'^[a-z0-9]{15}$')));
    expect(find.text('Hola, gracias por invitarme'), findsOneWidget);
    expect(find.text('Hoy'), findsOneWidget);
  });

  testWidgets('Un envío fallido conserva el texto y no duplica al reintentar', (
    tester,
  ) async {
    final repository = chatWith([]);
    await openChat(tester, repository);
    repository.error = const OfflineError();
    await tester.enterText(
      find.byKey(const ValueKey('message-composer')),
      'Hola',
    );
    await tester.tap(find.byKey(const ValueKey('send-message-button')));
    await tester.pumpAndSettle();
    expect(find.text(const OfflineError().userMessage), findsOneWidget);
    expect(find.text('Hola'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.byKey(const ValueKey('send-message-button')));
    await tester.pumpAndSettle();
    expect(repository.sent, hasLength(2));
    expect(repository.sent.first.id, repository.sent.last.id);
    expect(find.text(const OfflineError().userMessage), findsNothing);
  });

  testWidgets('Muestra mensajes y conversaciones nuevas en tiempo real', (
    tester,
  ) async {
    final repository = chatWith([]);
    await openChat(tester, repository);
    repository.receive(_message(1));
    repository.receive(_message(1));
    await tester.pumpAndSettle();
    expect(find.text('Texto 1'), findsOneWidget);
    expect(repository.messageRequests, hasLength(1));

    repository.addConversation(
      const ConversationRecord(
        'c2',
        null,
        peerId: 'user_c',
        peerName: 'Luis Nuevo',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Luis Nuevo'), findsOneWidget);
  });

  testWidgets('Reacciona, muestra quién reaccionó y fija', (tester) async {
    final repository = chatWith([
      _message(
        1,
        reactions: {
          '👍': ['user_b'],
        },
      ),
      _message(2, pinned: true),
    ]);
    await openChat(tester, repository);
    expect(find.byKey(const ValueKey('pinned-messages')), findsOneWidget);
    expect(find.text('👍 1'), findsOneWidget);
    expect(find.byTooltip('Ana Invitadora'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('reaction-m001-👍')));
    await tester.pumpAndSettle();
    expect(find.text('👍 2'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('message-menu-m001')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver reacciones'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Invitadora, Tú'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reaction-m001-👍')));
    await tester.pumpAndSettle();
    expect(find.text('👍 1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('message-menu-m001')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fijar mensaje'));
    await tester.pumpAndSettle();
    expect(repository.pins, [('m001', true)]);
    expect(find.byKey(const ValueKey('unpin-m001')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('unpin-m002')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('unpin-m002')), findsNothing);
  });

  testWidgets('Las interacciones ajenas llegan sin recargar', (tester) async {
    final repository = chatWith([_message(1)]);
    await openChat(tester, repository);
    repository.receive(
      _message(
        1,
        pinned: true,
        reactions: {
          '🎉': ['user_b'],
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('🎉 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('pinned-messages')), findsOneWidget);
    expect(repository.messageRequests, hasLength(1));
  });

  testWidgets('Avisa de la caída y recupera lo perdido al reconectar', (
    tester,
  ) async {
    final repository = chatWith([for (var i = 1; i <= 40; i++) _message(i)]);
    final presence = FakePresenceRepository()
      ..known = [
        UserPresence(
          userId: 'user_b',
          lastSeenAt: DateTime.now(),
          lastActiveAt: DateTime.now(),
        ),
      ];
    await openChat(tester, repository, presence: presence);
    expect(find.byKey(const ValueKey('connection-banner')), findsNothing);
    expect(find.text('Conectado'), findsOneWidget);

    presence.heartbeatError = const OfflineError();
    presence.onDisconnected!();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-banner')), findsOneWidget);
    expect(find.text('Estado no disponible'), findsOneWidget);

    // Más mensajes que una página: no debe quedar un hueco en el historial.
    for (var i = 41; i <= 90; i++) {
      repository.receive(_message(i), notify: false);
    }
    presence.heartbeatError = null;
    await tester.pump(heartbeatRetryInterval);
    await tester.pumpAndSettle();
    expect(presence.channelsOpened, 2);
    presence.onConnected!();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-banner')), findsNothing);
    expect(find.text('Texto 90'), findsOneWidget);
    expect(find.text('Conectado'), findsOneWidget);

    for (var i = 0; i < 16; i++) {
      await tester.drag(history(), const Offset(0, 900));
      await tester.pumpAndSettle();
    }
    expect(find.text('Texto 1'), findsOneWidget);
    expect(ChatController.pageSize, 30);
  });

  testWidgets('El botón de emojis inserta un emoji en el chat', (tester) async {
    final repository = chatWith([]);
    await openChat(tester, repository);
    await tester.tap(find.byKey(const ValueKey('emoji-composer-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'pulgar');
    await tester.pumpAndSettle();
    await tester.tap(find.text('👍').first);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('send-message-button')));
    await tester.pumpAndSettle();
    expect(repository.sent.single.content, '👍');
  });

  testWidgets('Permite reintentar cuando falla la carga', (tester) async {
    final repository = chatWith([])..error = const OfflineError();
    await openConversations(tester, conversations: repository);
    expect(find.text('No se pudieron cargar los datos.'), findsOneWidget);
    repository.error = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Invitadora'), findsOneWidget);
  });
}
