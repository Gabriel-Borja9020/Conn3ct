import 'dart:io';

import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/auth/data/pocketbase_auth_repository.dart';
import 'package:seraph_conn3ct/features/invitations/data/pocketbase_invitation_repository.dart';
import 'package:seraph_conn3ct/features/users/data/pocketbase_user_directory_repository.dart';

/// Comprobación de integración de búsqueda de usuarios e invitaciones.
///
/// Uso (cuenta ya registrada en el PocketBase local):
///   SERAPH_TEST_EMAIL=... SERAPH_TEST_PASSWORD=... \
///   SERAPH_TEST_PUBLIC_ID=... \
///   dart --packages=.dart_tool/package_config.json tool/check_user_features.dart
///
/// No muestra contraseñas, tokens ni el código de invitación.
Future<void> main() async {
  final email = Platform.environment['SERAPH_TEST_EMAIL'];
  final password = Platform.environment['SERAPH_TEST_PASSWORD'];
  final publicId = Platform.environment['SERAPH_TEST_PUBLIC_ID'];
  if (email == null || password == null || publicId == null) {
    stderr.writeln(
      'Define SERAPH_TEST_EMAIL, SERAPH_TEST_PASSWORD y SERAPH_TEST_PUBLIC_ID.',
    );
    exitCode = 64;
    return;
  }

  final baseUrl =
      Platform.environment['POCKETBASE_URL'] ?? 'http://127.0.0.1:8090';
  final client = PocketBase(baseUrl);
  final authRepository = PocketBaseAuthRepository(client);
  final directory = PocketBaseUserDirectoryRepository(client);
  final invitations = PocketBaseInvitationRepository(client);

  try {
    final user = await authRepository.login(email: email, password: password);
    stdout.writeln('Sesión iniciada: @${user.publicId}');

    final result = await directory.search(publicIdQuery: publicId, page: 1);
    final match = result.items.any((item) => item.publicId == publicId);
    if (!match) {
      throw StateError('El usuario autenticado no apareció en la búsqueda.');
    }
    stdout.writeln(
      'Búsqueda autenticada: ${result.items.length} resultado(s), '
      'coincidencia=$match, página=${result.page}, '
      'por_página=${result.perPage}',
    );

    final invitation = await invitations.createInvitation();
    final codeIsValid = RegExp(r'^[0-9]{9}$').hasMatch(invitation.code);
    final validHours =
        invitation.expiresAt.difference(DateTime.now()).inMinutes / 60;
    if (!codeIsValid || validHours < 23.8 || validHours > 24.2) {
      throw StateError('La invitación recibida no cumple el contrato.');
    }
    stdout.writeln(
      'Invitación emitida: id=${invitation.id}, '
      'código de 9 dígitos=$codeIsValid, '
      'vigencia≈${validHours.toStringAsFixed(1)} h '
      '(código no mostrado)',
    );

    await authRepository.logout();
    stdout.writeln('Cierre de sesión: ${client.authStore.token.isEmpty}');

    await _expectSessionExpired(
      () => directory.search(publicIdQuery: publicId, page: 1),
    );
    stdout.writeln('Búsqueda anónima rechazada: true');

    await _expectSessionExpired(invitations.createInvitation);
    stdout.writeln('Invitación anónima rechazada: true');
  } on AppError catch (error) {
    stderr.writeln('Error de dominio [${error.code}]: ${error.userMessage}');
    exitCode = 1;
  } catch (error) {
    stderr.writeln('Error inesperado: ${error.runtimeType}');
    exitCode = 1;
  } finally {
    client.close();
  }
}

Future<void> _expectSessionExpired(Future<Object?> Function() action) async {
  try {
    await action();
  } on SessionExpiredError {
    return;
  }
  throw StateError('La petición anónima no fue rechazada.');
}
