import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/app/app.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/auth/data/auth_repository_provider.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository_provider.dart';
import 'package:seraph_conn3ct/features/presence/data/presence_repository_provider.dart';

import 'helpers/auth_fakes.dart';
import 'helpers/conversation_fakes.dart';
import 'helpers/presence_fakes.dart';

void main() {
  testWidgets('La ruta inicial muestra la bienvenida', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('welcome-logo')), findsOneWidget);
    expect(find.text('Mensajería para Android y Windows'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Soy nuevo en la plataforma'), findsOneWidget);
    expect(find.text('Abrir conversaciones'), findsOneWidget);
    expect(find.text('Explorar chat de muestra'), findsNothing);
  });

  testWidgets(
    'El formulario de registro abre sin invitación y permite volver',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Soy nuevo en la plataforma'));
      await tester.pumpAndSettle();
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('Confirmar contraseña'), findsOneWidget);
      expect(find.text('Nombre visible'), findsOneWidget);
      expect(find.text('Identificador público'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(5));
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Soy nuevo en la plataforma'), findsOneWidget);
    },
  );

  testWidgets('El registro valida campos y crea la cuenta', (tester) async {
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          presenceRepositoryProvider.overrideWithValue(
            FakePresenceRepository(),
          ),
          conversationRepositoryProvider.overrideWithValue(
            FakeConversationRepository(),
          ),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soy nuevo en la plataforma'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ana@example.com');
    await tester.enterText(fields.at(1), 'Password123');
    await tester.enterText(fields.at(2), 'Password123');
    await tester.enterText(fields.at(3), 'Ana López');
    await tester.enterText(fields.at(4), 'ana_lopez');

    final submit = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(repository.registerEmail, 'ana@example.com');
    expect(repository.registerPassword, 'Password123');
    expect(repository.registerDisplayName, 'Ana López');
    expect(repository.registerPublicId, 'ana_lopez');
    expect(repository.registerInvitationCode, isNull);
    expect(find.text('Conversaciones'), findsOneWidget);
    expect(find.text('No hay conversaciones disponibles.'), findsOneWidget);
    expect(find.text('Sesión iniciada como Ana López'), findsNothing);
  });

  testWidgets('El botón Tengo un código revela el campo y envía el código', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          presenceRepositoryProvider.overrideWithValue(
            FakePresenceRepository(),
          ),
          conversationRepositoryProvider.overrideWithValue(
            FakeConversationRepository(),
          ),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soy nuevo en la plataforma'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('invitation-code-field')), findsNothing);
    final codeButton = find.byKey(const ValueKey('invitation-code-button'));
    await tester.ensureVisible(codeButton);
    expect(find.text('Tengo un código'), findsOneWidget);
    await tester.tap(codeButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('invitation-code-field')), findsOneWidget);
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(6));
    await tester.enterText(fields.at(0), '482910375');
    await tester.enterText(fields.at(1), 'ana@example.com');
    await tester.enterText(fields.at(2), 'Password123');
    await tester.enterText(fields.at(3), 'Password123');
    await tester.enterText(fields.at(4), 'Ana López');
    await tester.enterText(fields.at(5), 'ana_lopez');

    final submit = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(repository.registerInvitationCode, '482910375');
    expect(find.text('Conversaciones'), findsOneWidget);
  });

  testWidgets('El código de invitación es obligatorio si se elige esa opción', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          presenceRepositoryProvider.overrideWithValue(
            FakePresenceRepository(),
          ),
          conversationRepositoryProvider.overrideWithValue(
            FakeConversationRepository(),
          ),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soy nuevo en la plataforma'));
    await tester.pumpAndSettle();

    final codeButton = find.byKey(const ValueKey('invitation-code-button'));
    await tester.ensureVisible(codeButton);
    await tester.tap(codeButton);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'ana@example.com');
    await tester.enterText(fields.at(2), 'Password123');
    await tester.enterText(fields.at(3), 'Password123');
    await tester.enterText(fields.at(4), 'Ana');
    await tester.enterText(fields.at(5), 'ana');

    final submit = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Escribe el código de invitación.'), findsOneWidget);
    expect(repository.registerEmail, isNull);
  });

  testWidgets('El registro muestra un mensaje comprensible si falla', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..registerError = const ValidationError(
        message: 'El identificador público ya está en uso.',
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          presenceRepositoryProvider.overrideWithValue(
            FakePresenceRepository(),
          ),
        ],
        child: const SeraphApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soy nuevo en la plataforma'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ana@example.com');
    await tester.enterText(fields.at(1), 'Password123');
    await tester.enterText(fields.at(2), 'Password123');
    await tester.enterText(fields.at(3), 'Ana');
    await tester.enterText(fields.at(4), 'ana');

    final submit = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      find.text('El identificador público ya está en uso.'),
      findsOneWidget,
    );
    expect(find.text('Sesión iniciada como Ana'), findsNothing);
  });
}
