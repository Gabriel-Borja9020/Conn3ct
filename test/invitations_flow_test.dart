import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/app/app.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository.dart';
import 'package:seraph_conn3ct/features/invitations/data/invitation_repository_provider.dart';
import 'package:seraph_conn3ct/features/invitations/domain/issued_invitation.dart';

import 'helpers/conversation_fakes.dart';
import 'helpers/invitation_fakes.dart';

Future<void> _openConversations(
  WidgetTester tester,
  FakeInvitationRepository invitations,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(900, 1100);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        conversationRepositoryProvider.overrideWithValue(
          const EmptyConversationRepository(),
        ),
        invitationRepositoryProvider.overrideWithValue(invitations),
      ],
      child: const SeraphApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Abrir conversaciones'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Genera una invitación, muestra el código y lo copia', (
    tester,
  ) async {
    String? clipboardText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          final arguments = call.arguments as Map<Object?, Object?>;
          clipboardText = arguments['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    final repository = FakeInvitationRepository();
    await _openConversations(tester, repository);

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();

    expect(find.text('Configuración'), findsOneWidget);
    expect(find.text('Invitar a una persona'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('create-invitation-button')),
      findsOneWidget,
    );
    expect(repository.calls, 0);

    await tester.tap(find.byKey(const ValueKey('create-invitation-button')));
    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    final code = tester.widget<SelectableText>(
      find.byKey(const ValueKey('invitation-code')),
    );
    expect(code.data, '123456789');
    expect(
      find.textContaining('Válida hasta el 02/01/2030 a las 15:04'),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('copy-invitation-button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('copy-invitation-button')));
    await tester.pumpAndSettle();

    expect(clipboardText, contains('123456789'));
    expect(clipboardText, contains('24 horas'));
    expect(find.text('Invitación copiada al portapapeles.'), findsOneWidget);

    repository.invitation = IssuedInvitation(
      id: 'inv_2',
      code: '987654321',
      expiresAt: DateTime(2030, 1, 3, 9, 30),
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('create-another-invitation-button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('create-another-invitation-button')),
    );
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    final secondCode = tester.widget<SelectableText>(
      find.byKey(const ValueKey('invitation-code')),
    );
    expect(secondCode.data, '987654321');
    expect(find.text('Invitación copiada al portapapeles.'), findsNothing);

    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Configuración'), findsNothing);
    expect(find.text('Conversaciones'), findsOneWidget);
  });

  testWidgets('Muestra el error del servidor y permite volver a intentar', (
    tester,
  ) async {
    final repository = FakeInvitationRepository()
      ..error = const ValidationError(
        message: 'No se pudo generar la invitación.',
      );
    await _openConversations(tester, repository);

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create-invitation-button')));
    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(find.text('No se pudo generar la invitación.'), findsOneWidget);
    expect(find.byKey(const ValueKey('invitation-code')), findsNothing);
    expect(
      find.byKey(const ValueKey('create-invitation-button')),
      findsOneWidget,
    );

    repository.error = null;
    await tester.tap(find.byKey(const ValueKey('create-invitation-button')));
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(find.text('No se pudo generar la invitación.'), findsNothing);
    expect(find.byKey(const ValueKey('invitation-code')), findsOneWidget);
  });

  testWidgets('La sesión expirada se informa al generar la invitación', (
    tester,
  ) async {
    final repository = FakeInvitationRepository()
      ..error = const SessionExpiredError();
    await _openConversations(tester, repository);

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create-invitation-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Tu sesión expiró. Inicia sesión nuevamente.'),
      findsOneWidget,
    );
  });
}
