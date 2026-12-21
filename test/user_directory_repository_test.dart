import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/users/data/pocketbase_user_directory_repository.dart';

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

  group('PocketBaseUserDirectoryRepository', () {
    test(
      'search consulta la ruta paginada y proyecta solo campos públicos',
      () async {
        final client = clientFor((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/seraph/users/search');
          expect(request.url.queryParameters, {'q': 'ana', 'page': '2'});
          return jsonResponse({
            'items': [
              {
                'id': 'user_1',
                'public_id': 'ana_lopez',
                'display_name': 'Ana López',
                'bio': 'Hola a todos',
              },
              {'id': 'user_2', 'public_id': 'ana_2'},
            ],
            'page': 2,
            'per_page': 5,
            'has_more': true,
          });
        });
        final repository = PocketBaseUserDirectoryRepository(client);

        final result = await repository.search(publicIdQuery: 'ana', page: 2);

        expect(result.page, 2);
        expect(result.perPage, 5);
        expect(result.hasMore, isTrue);
        expect(result.items, hasLength(2));
        expect(result.items.first.id, 'user_1');
        expect(result.items.first.publicId, 'ana_lopez');
        expect(result.items.first.displayName, 'Ana López');
        expect(result.items.first.bio, 'Hola a todos');
        expect(result.items.last.displayName, '');
      },
    );

    test(
      'search traduce 400 a ValidationError con el mensaje del servidor',
      () async {
        final client = clientFor((request) async {
          return jsonResponse({
            'code': 400,
            'message': 'El identificador público no es válido.',
            'data': <String, dynamic>{},
          }, status: 400);
        });
        final repository = PocketBaseUserDirectoryRepository(client);

        await expectLater(
          repository.search(publicIdQuery: 'a b', page: 1),
          throwsA(
            isA<ValidationError>().having(
              (error) => error.userMessage,
              'userMessage',
              'El identificador público no es válido.',
            ),
          ),
        );
      },
    );

    test('search traduce 401 a SessionExpiredError', () async {
      final client = clientFor((request) async {
        return jsonResponse({
          'code': 401,
          'message': 'Failed to authenticate.',
          'data': <String, dynamic>{},
        }, status: 401);
      });
      final repository = PocketBaseUserDirectoryRepository(client);

      await expectLater(
        repository.search(publicIdQuery: 'ana', page: 1),
        throwsA(isA<SessionExpiredError>()),
      );
    });

    test('search rechaza una respuesta con elementos incompletos', () async {
      final client = clientFor((request) async {
        return jsonResponse({
          'items': [
            {'id': 'user_1', 'public_id': ''},
          ],
          'page': 1,
          'per_page': 5,
          'has_more': false,
        });
      });
      final repository = PocketBaseUserDirectoryRepository(client);

      await expectLater(
        repository.search(publicIdQuery: 'ana', page: 1),
        throwsA(isA<UnexpectedError>()),
      );
    });

    test('fetchPublicProfile consulta el identificador codificado', () async {
      final client = clientFor((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/seraph/users/ana_lopez');
        return jsonResponse({
          'id': 'user_1',
          'public_id': 'ana_lopez',
          'display_name': 'Ana López',
          'bio': 'Hola',
        });
      });
      final repository = PocketBaseUserDirectoryRepository(client);

      final user = await repository.fetchPublicProfile('ana_lopez');

      expect(user.publicId, 'ana_lopez');
      expect(user.displayName, 'Ana López');
    });
  });
}
