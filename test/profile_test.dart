import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/core/network/server_address.dart';
import 'package:seraph_conn3ct/core/widgets/user_avatar.dart';
import 'package:seraph_conn3ct/features/auth/domain/avatar_image.dart';
import 'package:seraph_conn3ct/features/profile/data/avatar_picker.dart';

import 'helpers/app_harness.dart';
import 'helpers/auth_fakes.dart';

final _png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 0]);

void main() {
  test('La foto se valida por su contenido y tamaño', () {
    expect(AvatarImage(_png).extension, 'png');
    expect(
      AvatarImage(Uint8List.fromList([255, 216, 255, 224])).extension,
      'jpg',
    );
    expect(
      () => AvatarImage(Uint8List.fromList('texto'.codeUnits)),
      throwsA(isA<ValidationError>()),
    );
    expect(
      () => AvatarImage(Uint8List(AvatarImage.maxBytes + 1)),
      throwsA(isA<ValidationError>()),
    );
  });

  test('Completa la dirección del servidor', () {
    expect(normalizeServerAddress(' 192.168.1.9 '), 'http://192.168.1.9:8090');
    expect(normalizeServerAddress('http://pc:9000'), 'http://pc:9000');
    expect(normalizeServerAddress('https://x.test'), 'https://x.test');
    for (final invalid in ['', 'ftp://x', 'a b']) {
      expect(
        () => normalizeServerAddress(invalid),
        throwsA(isA<ValidationError>()),
      );
    }
  });

  Future<void> changeAvatar(
    WidgetTester tester,
    FakeAuthRepository auth,
    Future<AvatarImage?> Function() picker,
  ) async {
    await openConversations(
      tester,
      auth: auth,
      overrides: [avatarPickerProvider.overrideWithValue(picker)],
    );
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('change-avatar-button')));
    await tester.pumpAndSettle();
  }

  testWidgets('Actualiza la foto y usa la inicial si no carga', (tester) async {
    final auth = FakeAuthRepository();
    await changeAvatar(tester, auth, () async => AvatarImage(_png));
    expect(auth.updatedAvatar?.extension, 'png');
    expect(find.text('Foto de perfil actualizada.'), findsOneWidget);
    final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
    expect(avatar.imageUrl, endsWith('avatar.png'));
    // El cliente HTTP de pruebas responde 400 a cualquier imagen.
    expect(find.text('U'), findsOneWidget);
  });

  testWidgets('Muestra el error al subir la foto', (tester) async {
    final auth = FakeAuthRepository()..updateAvatarError = const OfflineError();
    await changeAvatar(tester, auth, () async => AvatarImage(_png));
    expect(find.text(const OfflineError().userMessage), findsOneWidget);
  });

  testWidgets('Cancelar la selección no cambia nada', (tester) async {
    final auth = FakeAuthRepository();
    await changeAvatar(tester, auth, () async => null);
    expect(auth.updatedAvatar, isNull);
    expect(find.text('Foto de perfil actualizada.'), findsNothing);
  });

  testWidgets('El diálogo de servidor rechaza una dirección sin respuesta', (
    tester,
  ) async {
    await pumpApp(
      tester,
      overrides: [
        serverCheckProvider.overrideWithValue(
          (_) async => throw const OfflineError(),
        ),
      ],
    );
    await tester.tap(find.byKey(const ValueKey('server-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('server-address-field')),
      '192.168.1.77',
    );
    await tester.tap(find.byKey(const ValueKey('save-server-button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No responde ningún servidor'), findsOneWidget);
  });
}
