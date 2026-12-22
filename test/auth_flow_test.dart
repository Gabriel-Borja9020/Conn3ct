import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/app/app.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/auth/data/auth_repository_provider.dart';
import 'package:seraph_conn3ct/features/auth/domain/auth_user.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository_provider.dart';
import 'package:seraph_conn3ct/features/presence/data/presence_repository_provider.dart';

import 'helpers/auth_fakes.dart';
import 'helpers/conversation_fakes.dart';
import 'helpers/presence_fakes.dart';

void main() {
  testWidgets('Iniciar sesión entra a la plataforma con credenciales válidas', (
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
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Accede a tu cuenta'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), ' ana@example.com ');
    await tester.enterText(fields.at(1), 'Password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    expect(repository.loginEmail, 'ana@example.com');
    expect(repository.loginPassword, 'Password123');
    expect(find.text('Conversaciones'), findsOneWidget);
    expect(find.text('No hay conversaciones disponibles.'), findsOneWidget);
    expect(find.text('Sesión iniciada como Usuario A'), findsNothing);
  });

  testWidgets('Iniciar sesión muestra credenciales incorrectas sin detalles', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..loginError = const InvalidCredentialsError();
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
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ana@example.com');
    await tester.enterText(fields.at(1), 'mal');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Correo electrónico o contraseña incorrectos.'),
      findsOneWidget,
    );
    expect(find.text('Accede a tu cuenta'), findsOneWidget);
    expect(find.text('Sesión iniciada como Usuario A'), findsNothing);
  });

  testWidgets('Restaura la sesión y permite cerrar sesión', (tester) async {
    final repository = FakeAuthRepository()
      ..restoredUser = const AuthUser(
        id: 'user_a',
        email: 'a@example.com',
        publicId: 'usuario_a',
        displayName: 'Usuario A',
        bio: '',
        discoverable: true,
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

    expect(find.text('Sesión iniciada como Usuario A'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsNothing);
    expect(find.text('Explorar chat de muestra'), findsNothing);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(repository.logoutCalled, isTrue);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Soy nuevo en la plataforma'), findsOneWidget);
  });
}
