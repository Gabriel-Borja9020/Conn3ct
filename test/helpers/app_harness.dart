import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seraph_conn3ct/app/app.dart';
import 'package:seraph_conn3ct/features/auth/data/auth_repository_provider.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository_provider.dart';
import 'package:seraph_conn3ct/features/conversations/domain/conversation_repository.dart';
import 'package:seraph_conn3ct/features/presence/data/presence_repository_provider.dart';

import 'auth_fakes.dart';
import 'conversation_fakes.dart';
import 'presence_fakes.dart';

/// Abre la aplicación con repositorios simulados.
Future<void> pumpApp(
  WidgetTester tester, {
  FakeAuthRepository? auth,
  ConversationRepository? conversations,
  FakePresenceRepository? presence,
  List<Override> overrides = const [],
  Size size = const Size(900, 1100),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
        conversationRepositoryProvider.overrideWithValue(
          conversations ?? FakeConversationRepository(),
        ),
        presenceRepositoryProvider.overrideWithValue(
          presence ?? FakePresenceRepository(),
        ),
        ...overrides,
      ],
      child: const SeraphApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Repositorio con la sesión de `user_a` ya iniciada.
FakeAuthRepository signedIn([FakeAuthRepository? auth]) {
  final repository = auth ?? FakeAuthRepository();
  return repository..restoredUser ??= repository.user;
}

/// Abre Conversaciones con la sesión iniciada.
Future<void> openConversations(
  WidgetTester tester, {
  FakeAuthRepository? auth,
  ConversationRepository? conversations,
  FakePresenceRepository? presence,
  List<Override> overrides = const [],
  Size size = const Size(900, 1100),
}) async {
  await pumpApp(
    tester,
    auth: signedIn(auth),
    conversations: conversations,
    presence: presence,
    overrides: overrides,
    size: size,
  );
  await tester.tap(find.text('Abrir conversaciones'));
  await tester.pumpAndSettle();
}
