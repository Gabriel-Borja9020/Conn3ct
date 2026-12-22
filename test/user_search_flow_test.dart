import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/app/app.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository.dart';
import 'package:seraph_conn3ct/features/users/data/user_directory_repository_provider.dart';
import 'package:seraph_conn3ct/features/users/domain/public_user.dart';
import 'package:seraph_conn3ct/features/users/presentation/user_search_controller.dart';

import 'helpers/conversation_fakes.dart';
import 'helpers/user_search_fakes.dart';

Future<void> _openConversations(
  WidgetTester tester,
  FakeUserDirectoryRepository directory, {
  Size size = const Size(900, 1100),
  ConversationRepository conversationRepository =
      const EmptyConversationRepository(),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        conversationRepositoryProvider.overrideWithValue(
          conversationRepository,
        ),
        userDirectoryRepositoryProvider.overrideWithValue(directory),
        userSearchDebounceProvider.overrideWithValue(Duration.zero),
      ],
      child: const SeraphApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Abrir conversaciones'));
  await tester.pumpAndSettle();
}

class _RequestConversationRepository extends EmptyConversationRepository {
  final requested = <String>[];
  final sent = <(String, String)>[];
  final _messages = <MessageRecord>[];
  Object? error;

  @override
  Future<ConversationRecord> requestConversation(String userId) async {
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    requested.add(userId);
    return const ConversationRecord(
      'c_new',
      null,
      peerId: 'u1',
      peerPublicId: 'ana_1',
      peerName: 'Ana 1',
    );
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
    final message = MessageRecord('m${_messages.length + 1}', 'me', content);
    _messages.add(message);
    return message;
  }
}

List<PublicUser> _anaUsers(int count) {
  return [
    for (var i = 1; i <= count; i++)
      PublicUser(
        id: 'u$i',
        publicId: 'ana_$i',
        displayName: 'Ana $i',
        bio: i == 1 ? 'Biografía pública de Ana.' : '',
      ),
  ];
}

void main() {
  testWidgets(
    'La pantalla de conversaciones muestra buscador y botón de configuración',
    (tester) async {
      await _openConversations(
        tester,
        FakeUserDirectoryRepository(),
        size: const Size(390, 800),
      );

      expect(find.byKey(const ValueKey('user-search-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings-button')), findsOneWidget);
      expect(find.byTooltip('Configuración'), findsOneWidget);
      expect(find.text('No hay conversaciones disponibles.'), findsOneWidget);
    },
  );

  testWidgets(
    'Busca usuarios por identificador, pagina resultados y abre el perfil',
    (tester) async {
      final directory = FakeUserDirectoryRepository(_anaUsers(7));
      await _openConversations(tester, directory);

      await tester.enterText(
        find.byKey(const ValueKey('user-search-field')),
        ' @Ana ',
      );
      await tester.pumpAndSettle();

      expect(directory.requests, [(query: 'ana', page: 1)]);
      expect(find.text('Ana 1'), findsOneWidget);
      expect(find.text('@ana_1'), findsOneWidget);
      expect(find.text('Ana 5'), findsOneWidget);
      expect(find.text('Ana 6'), findsNothing);

      await tester.ensureVisible(find.text('Cargar más'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cargar más'));
      await tester.pumpAndSettle();

      expect(directory.requests.last, (query: 'ana', page: 2));
      expect(find.text('Ana 6'), findsOneWidget);
      expect(find.text('Ana 7'), findsOneWidget);
      expect(find.text('Cargar más'), findsNothing);

      await tester.ensureVisible(find.text('Ana 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ana 1'));
      await tester.pumpAndSettle();
      expect(find.text('Perfil público'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Biografía pública de Ana.'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.text('Perfil público'), findsNothing);

      await tester.tap(find.byTooltip('Limpiar búsqueda'));
      await tester.pumpAndSettle();
      expect(find.text('Ana 1'), findsNothing);
      expect(find.text('No hay conversaciones disponibles.'), findsOneWidget);
    },
  );

  testWidgets('El perfil permite enviar solicitud y abre el chat', (
    tester,
  ) async {
    final directory = FakeUserDirectoryRepository(_anaUsers(1));
    final conversations = _RequestConversationRepository();
    await _openConversations(
      tester,
      directory,
      conversationRepository: conversations,
    );

    await tester.enterText(
      find.byKey(const ValueKey('user-search-field')),
      'ana',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana 1'));
    await tester.pumpAndSettle();

    expect(find.text('Enviar solicitud'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('send-request-button')));
    await tester.pumpAndSettle();

    expect(conversations.requested, ['u1']);
    expect(find.text('Perfil público'), findsNothing);
    expect(find.byKey(const ValueKey('message-composer')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('message-composer')),
      'Hola Ana',
    );
    await tester.tap(find.byKey(const ValueKey('send-message-button')));
    await tester.pumpAndSettle();
    expect(conversations.sent, [('c_new', 'Hola Ana')]);
  });

  testWidgets('Muestra el error si la solicitud no se puede enviar', (
    tester,
  ) async {
    final directory = FakeUserDirectoryRepository(_anaUsers(1));
    final conversations = _RequestConversationRepository()
      ..error = const ValidationError(
        message: 'No puedes enviarte una solicitud a ti mismo.',
      );
    await _openConversations(
      tester,
      directory,
      conversationRepository: conversations,
    );

    await tester.enterText(
      find.byKey(const ValueKey('user-search-field')),
      'ana',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('send-request-button')));
    await tester.pumpAndSettle();

    expect(find.text('Perfil público'), findsOneWidget);
    expect(
      find.text('No puedes enviarte una solicitud a ti mismo.'),
      findsOneWidget,
    );
  });

  testWidgets('Muestra el estado vacío cuando no hay coincidencias', (
    tester,
  ) async {
    final directory = FakeUserDirectoryRepository();
    await _openConversations(tester, directory);

    await tester.enterText(
      find.byKey(const ValueKey('user-search-field')),
      'nadie',
    );
    await tester.pumpAndSettle();

    expect(find.text('No se encontraron usuarios'), findsOneWidget);
    expect(
      find.text(
        'No hay perfiles visibles que coincidan con ese identificador.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Valida el identificador antes de consultar al servidor', (
    tester,
  ) async {
    final directory = FakeUserDirectoryRepository();
    await _openConversations(tester, directory);

    await tester.enterText(
      find.byKey(const ValueKey('user-search-field')),
      'ana lopez!',
    );
    await tester.pumpAndSettle();

    expect(directory.requests, isEmpty);
    expect(
      find.text(
        'El identificador público solo admite letras minúsculas, números y '
        'guion bajo (máximo 20 caracteres).',
      ),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('Permite reintentar la búsqueda y la carga de más páginas', (
    tester,
  ) async {
    final directory = FakeUserDirectoryRepository(_anaUsers(6))
      ..error = const OfflineError();
    await _openConversations(tester, directory);

    await tester.enterText(
      find.byKey(const ValueKey('user-search-field')),
      'ana',
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Sin conexión. Revisa tu red e inténtalo nuevamente.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);

    directory.error = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Ana 1'), findsOneWidget);
    expect(find.text('Cargar más'), findsOneWidget);

    directory
      ..error = const OfflineError()
      ..failOnPage = 2;
    await tester.ensureVisible(find.text('Cargar más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();
    expect(find.text('Ana 5'), findsOneWidget);
    expect(find.text('Reintentar carga'), findsOneWidget);

    directory.error = null;
    await tester.ensureVisible(find.text('Reintentar carga'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reintentar carga'));
    await tester.pumpAndSettle();
    expect(find.text('Ana 6'), findsOneWidget);
    expect(find.text('Reintentar carga'), findsNothing);
  });
}
