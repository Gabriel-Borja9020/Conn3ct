import 'dart:io';

import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/auth/data/pocketbase_auth_repository.dart';

/// Comprobación de integración contra un PocketBase local.
///
/// Uso:
///   SERAPH_TEST_EMAIL=... SERAPH_TEST_PASSWORD=... \
///   SERAPH_TEST_DISPLAY_NAME=... SERAPH_TEST_PUBLIC_ID=... \
///   dart --packages=.dart_tool/package_config.json tool/check_auth.dart
Future<void> main() async {
  final email = Platform.environment['SERAPH_TEST_EMAIL'];
  final password = Platform.environment['SERAPH_TEST_PASSWORD'];
  final displayName = Platform.environment['SERAPH_TEST_DISPLAY_NAME'];
  final publicId = Platform.environment['SERAPH_TEST_PUBLIC_ID'];
  if (email == null ||
      password == null ||
      displayName == null ||
      publicId == null) {
    stderr.writeln(
      'Define SERAPH_TEST_EMAIL, SERAPH_TEST_PASSWORD, '
      'SERAPH_TEST_DISPLAY_NAME y SERAPH_TEST_PUBLIC_ID.',
    );
    exitCode = 64;
    return;
  }

  final baseUrl =
      Platform.environment['POCKETBASE_URL'] ?? 'http://127.0.0.1:8090';
  final client = PocketBase(baseUrl);
  final repository = PocketBaseAuthRepository(client);

  try {
    try {
      final registered = await repository.register(
        email: email,
        password: password,
        displayName: displayName,
        publicId: publicId,
      );
      stdout.writeln(
        'Registro correcto: @${registered.publicId} '
        '(${registered.email}, ${registered.displayName})',
      );
    } on ValidationError catch (error) {
      stdout.writeln('Registro no completado: ${error.userMessage}');
    }

    await repository.logout();
    stdout.writeln(
      'Cierre de sesión tras registro: ${client.authStore.token.isEmpty}',
    );

    final loggedIn = await repository.login(email: email, password: password);
    stdout.writeln(
      'Inicio de sesión correcto: @${loggedIn.publicId} '
      '(${loggedIn.displayName})',
    );

    final restored = await repository.restoreSession();
    stdout.writeln('Sesión restaurada correctamente: ${restored != null}');

    await repository.logout();
    stdout.writeln(
      'Cierre de sesión correcto: ${client.authStore.token.isEmpty}',
    );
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
