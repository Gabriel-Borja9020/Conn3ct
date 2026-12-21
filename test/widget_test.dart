import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/app/app.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/auth/data/auth_repository_provider.dart';

import 'helpers/auth_fakes.dart';

void main() {
  testWidgets('La ruta inicial muestra la bienvenida', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('welcome-logo')), findsOneWidget);
    expect(find.text('Mensajería para Android y Windows'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Soy nuevo en la plataforma'), findsOneWidget);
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
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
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
    expect(find.text('Sesión iniciada como Ana López'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);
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
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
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
