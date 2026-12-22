import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository.dart';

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

  group('PocketBaseConversationRepository', () {
    test(
      'conversations consulta la ruta y proyecta el perfil público',
      () async {
        final client = clientFor((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/seraph/conversations');
          expect(request.url.queryParameters['page'], '2');
          return jsonResponse({
            'items': [
              {
                'id': 'conv_1',
                'last_activity': '2026-12-21 12:00:00.000Z',
                'peer': {
                  'id': 'user_a',
                  'public_id': 'ana_inv',
                  'display_name': 'Ana Invitadora',
                  'bio': '',
                },
                'last_message': {
                  'id': 'msg_1',
                  'sender': 'user_a',
                  'content': 'Hola',
                  'created': '2026-12-21 12:00:00.000Z',
                },
              },
            ],
            'page': 2,
            'per_page': 20,
            'has_more': true,
          });
        });
        final repository = PocketBaseConversationRepository(client);

        final page = await repository.conversations(2);

        expect(page.hasMore, isTrue);
        expect(page.items.single.id, 'conv_1');
        expect(page.items.single.title, 'Ana Invitadora');
        expect(page.items.single.peerPublicId, 'ana_inv');
        expect(page.items.single.lastMessage, 'Hola');
        expect(page.items.single.lastActivity, isNotNull);
      },
    );

    test(
      'sendMessage envía el mensaje y devuelve el registro creado',
      () async {
        Map<String, dynamic>? sentBody;
        final client = clientFor((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/seraph/messages/send');
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse({
            'id': 'msg_2',
            'conversation_id': 'conv_1',
            'sender': 'user_b',
            'content': 'Hola Ana',
            'created': '2026-12-21 12:01:00.000Z',
          });
        });
        final repository = PocketBaseConversationRepository(client);

        final message = await repository.sendMessage('conv_1', 'Hola Ana');

        expect(sentBody, {'conversation_id': 'conv_1', 'content': 'Hola Ana'});
        expect(message.id, 'msg_2');
        expect(message.senderId, 'user_b');
        expect(message.content, 'Hola Ana');
      },
    );

    test(
      'requestConversation crea la solicitud y devuelve la conversación',
      () async {
        Map<String, dynamic>? sentBody;
        final client = clientFor((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/seraph/contacts/request');
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse({
            'conversation_id': 'conv_9',
            'peer': {
              'id': 'user_a',
              'public_id': 'ana_1',
              'display_name': 'Ana 1',
              'bio': '',
            },
            'created': true,
          });
        });
        final repository = PocketBaseConversationRepository(client);

        final conversation = await repository.requestConversation('user_a');

        expect(sentBody, {'user_id': 'user_a'});
        expect(conversation.id, 'conv_9');
        expect(conversation.title, 'Ana 1');
        expect(conversation.peerId, 'user_a');
        expect(conversation.peerPublicId, 'ana_1');
      },
    );

    test('requestConversation traduce un perfil no disponible', () async {
      final client = clientFor((request) async {
        return jsonResponse({
          'code': 404,
          'message': 'El perfil solicitado no está disponible.',
          'data': <String, dynamic>{},
        }, status: 404);
      });
      final repository = PocketBaseConversationRepository(client);

      await expectLater(
        repository.requestConversation('user_x'),
        throwsA(isA<NotFoundError>()),
      );
    });

    test(
      'pinnedMessages filtra los mensajes fijados y lee reacciones',
      () async {
        final client = clientFor((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/collections/messages/records');
          expect(request.url.queryParameters['filter'], contains('pinned'));
          return jsonResponse({
            'page': 1,
            'perPage': 50,
            'totalItems': 1,
            'totalPages': 1,
            'items': [
              {
                'id': 'msg_pin',
                'sender': 'user_a',
                'content': 'Importante',
                'created': '2026-12-21 12:00:00.000Z',
                'pinned': true,
                'pinned_at': '2026-12-21 12:05:00.000Z',
                'reactions': {
                  '👍': ['user_b'],
                },
              },
            ],
          });
        });
        final repository = PocketBaseConversationRepository(client);

        final page = await repository.pinnedMessages('conv_1');

        expect(page.items.single.id, 'msg_pin');
        expect(page.items.single.pinned, isTrue);
        expect(page.items.single.pinnedAt, isNotNull);
        expect(page.items.single.reactions['👍'], ['user_b']);
        expect(page.items.single.hasUserReaction('👍', 'user_b'), isTrue);
        expect(page.items.single.hasUserReaction('👍', 'user_a'), isFalse);
      },
    );

    test('toggleReaction llama a la ruta de reacciones', () async {
      Map<String, dynamic>? sentBody;
      final client = clientFor((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/seraph/messages/msg_1/reactions');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          'id': 'msg_1',
          'reactions': {
            '👍': ['user_a'],
          },
        });
      });
      final repository = PocketBaseConversationRepository(client);

      await repository.toggleReaction('msg_1', '👍');

      expect(sentBody, {'emoji': '👍'});
    });

    test('setPinned llama a la ruta de fijado', () async {
      Map<String, dynamic>? sentBody;
      final client = clientFor((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/seraph/messages/msg_1/pin');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          'id': 'msg_1',
          'pinned': true,
          'pinned_at': '2026-12-21 12:05:00.000Z',
        });
      });
      final repository = PocketBaseConversationRepository(client);

      await repository.setPinned('msg_1', true);

      expect(sentBody, {'pinned': true});
    });

    test('sendMessage traduce un error de permiso', () async {
      final client = clientFor((request) async {
        return jsonResponse({
          'code': 403,
          'message': 'No tienes permiso para escribir en esta conversación.',
          'data': <String, dynamic>{},
        }, status: 403);
      });
      final repository = PocketBaseConversationRepository(client);

      await expectLater(
        repository.sendMessage('conv_1', 'Hola'),
        throwsA(isA<ForbiddenError>()),
      );
    });
  });
}
