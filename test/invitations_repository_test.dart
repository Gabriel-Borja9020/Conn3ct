import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/invitations/data/pocketbase_invitation_repository.dart';

void main() {
  http.Response jsonResponse(Object body, {int status = 200}) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
  }

  PocketBase clientFor(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    final client = PocketBase(
      'http://127.0.0.1:8090',
      httpClientFactory: () => MockClient(handler),
    );
    addTearDown(client.close);
    return client;
  }

  group('PocketBaseInvitationRepository', () {
    test(
      'createInvitation llama a la ruta autenticada y valida la respuesta',
      () async {
        final client = clientFor((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/seraph/invitations/create');
          return jsonResponse({
            'id': 'inv_123',
            'code': '482910375',
            'expires_at': '2026-12-22 12:00:00.000Z',
          });
        });
        final repository = PocketBaseInvitationRepository(client);

        final invitation = await repository.createInvitation();

        expect(invitation.id, 'inv_123');
        expect(invitation.code, '482910375');
        expect(invitation.expiresAt.toUtc(), DateTime.utc(2026, 12, 22, 12));
      },
    );

    test('createInvitation rechaza códigos que no tienen 9 dígitos', () async {
      final client = clientFor((request) async {
        return jsonResponse({
          'id': 'inv_123',
          'code': '12345',
          'expires_at': '2026-12-22 12:00:00.000Z',
        });
      });
      final repository = PocketBaseInvitationRepository(client);

      await expectLater(
        repository.createInvitation(),
        throwsA(isA<UnexpectedError>()),
      );
    });

    test('createInvitation rechaza una caducidad inválida', () async {
      final client = clientFor((request) async {
        return jsonResponse({
          'id': 'inv_123',
          'code': '482910375',
          'expires_at': 'no-es-fecha',
        });
      });
      final repository = PocketBaseInvitationRepository(client);

      await expectLater(
        repository.createInvitation(),
        throwsA(isA<UnexpectedError>()),
      );
    });

    test('createInvitation traduce 401 a SessionExpiredError', () async {
      final client = clientFor((request) async {
        return jsonResponse({
          'code': 401,
          'message': 'Failed to authenticate.',
          'data': <String, dynamic>{},
        }, status: 401);
      });
      final repository = PocketBaseInvitationRepository(client);

      await expectLater(
        repository.createInvitation(),
        throwsA(isA<SessionExpiredError>()),
      );
    });

    test(
      'createInvitation conserva el mensaje seguro de límite de intentos',
      () async {
        final client = clientFor((request) async {
          return jsonResponse({
            'code': 429,
            'message': 'Has generado demasiadas invitaciones. Espera antes de intentarlo de nuevo.',
            'data': <String, dynamic>{},
          }, status: 429);
        });
        final repository = PocketBaseInvitationRepository(client);

        await expectLater(
          repository.createInvitation(),
          throwsA(
            isA<RateLimitedError>().having(
              (error) => error.userMessage,
              'userMessage',
              'Has generado demasiadas invitaciones. Espera antes de intentarlo de nuevo.',
            ),
          ),
        );
      },
    );

    test('createInvitation sin conexión lanza OfflineError', () async {
      final client = clientFor((request) async {
        throw http.ClientException('sin red', request.url);
      });
      final repository = PocketBaseInvitationRepository(client);

      await expectLater(
        repository.createInvitation(),
        throwsA(isA<OfflineError>()),
      );
    });

    test('createInvitation con timeout lanza TimeoutError', () async {
      final client = clientFor((request) async {
        throw TimeoutException('agotado');
      });
      final repository = PocketBaseInvitationRepository(client);

      await expectLater(
        repository.createInvitation(),
        throwsA(isA<TimeoutError>()),
      );
    });
  });
}
