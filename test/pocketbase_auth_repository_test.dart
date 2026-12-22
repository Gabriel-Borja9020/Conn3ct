import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/features/auth/data/pocketbase_auth_repository.dart';

import 'helpers/auth_fakes.dart';

void main() {
  Map<String, dynamic> recordJson({
    String id = 'user_a',
    String email = 'a@example.com',
    String publicId = 'usuario_a',
    String displayName = 'Usuario A',
    String bio = '',
    bool discoverable = true,
  }) {
    return {
      'collectionId': 'pbc_users',
      'collectionName': 'users',
      'id': id,
      'email': email,
      'public_id': publicId,
      'display_name': displayName,
      'bio': bio,
      'discoverable': discoverable,
      'verified': false,
      'emailVisibility': false,
      'created': '2026-01-01 00:00:00.000Z',
      'updated': '2026-01-01 00:00:00.000Z',
    };
  }

  String fakeJwt({required int exp}) {
    String encode(Map<String, dynamic> payload) {
      final bytes = utf8.encode(jsonEncode(payload));
      return base64Url.encode(bytes).replaceAll('=', '');
    }

    final header = encode({'alg': 'HS256', 'typ': 'JWT'});
    final payload = encode({
      'exp': exp,
      'id': 'user_a',
      'type': 'auth',
      'collectionId': 'pbc_users',
    });
    return '$header.$payload.firma';
  }

  final validToken = fakeJwt(
    exp:
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
        1000,
  );
  final expiredToken = fakeJwt(
    exp:
        DateTime.now()
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch ~/
        1000,
  );

  http.Response jsonResponse(Object body, {int status = 200}) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
  }

  ({PocketBase client, InMemorySessionStore store}) createClient(
    Future<http.Response> Function(http.Request request) handler, {
    String? initial,
  }) {
    final store = InMemorySessionStore(initial);
    final authStore = AsyncAuthStore(
      save: store.write,
      clear: store.clear,
      initial: initial,
    );
    final client = PocketBase(
      'http://127.0.0.1:8090',
      authStore: authStore,
      httpClientFactory: () => MockClient(handler),
    );
    addTearDown(client.close);
    return (client: client, store: store);
  }

  group('PocketBaseAuthRepository', () {
    test(
      'restoreSession sin token devuelve null sin llamar al servidor',
      () async {
        var requests = 0;
        final ctx = createClient((request) async {
          requests++;
          return jsonResponse({});
        });
        final repository = PocketBaseAuthRepository(ctx.client);

        expect(await repository.restoreSession(), isNull);
        expect(requests, 0);
      },
    );

    test(
      'restoreSession válido renueva el token y devuelve el usuario',
      () async {
        final initial = jsonEncode({
          'token': validToken,
          'model': recordJson(displayName: 'Anterior'),
        });
        final ctx = createClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/collections/users/auth-refresh');
          expect(request.headers['Authorization'], validToken);
          return jsonResponse({
            'token': validToken,
            'record': recordJson(displayName: 'Actualizado'),
          });
        }, initial: initial);
        final repository = PocketBaseAuthRepository(ctx.client);

        final user = await repository.restoreSession();

        expect(user, isNotNull);
        expect(user!.displayName, 'Actualizado');
        expect(user.email, 'a@example.com');
        expect(user.publicId, 'usuario_a');
      },
    );

    test('restoreSession con 401 limpia la sesión', () async {
      final initial = jsonEncode({'token': validToken, 'model': recordJson()});
      final ctx = createClient((request) async {
        return jsonResponse({
          'code': 401,
          'message': 'Failed to authenticate.',
          'data': <String, dynamic>{},
        }, status: 401);
      }, initial: initial);
      final repository = PocketBaseAuthRepository(ctx.client);

      await expectLater(
        repository.restoreSession(),
        throwsA(isA<SessionExpiredError>()),
      );
      expect(ctx.client.authStore.token, isEmpty);
      await pumpEventQueue();
      expect(ctx.store.value, isNull);
    });

    test('restoreSession con token expirado limpia y falla', () async {
      final initial = jsonEncode({
        'token': expiredToken,
        'model': recordJson(),
      });
      final ctx = createClient((request) async {
        fail('No debe llamar al servidor con un token expirado.');
      }, initial: initial);
      final repository = PocketBaseAuthRepository(ctx.client);

      await expectLater(
        repository.restoreSession(),
        throwsA(isA<SessionExpiredError>()),
      );
      expect(ctx.client.authStore.token, isEmpty);
    });

    test('restoreSession sin conexión conserva el usuario en caché', () async {
      final initial = jsonEncode({
        'token': validToken,
        'model': recordJson(displayName: 'En caché'),
      });
      final ctx = createClient((request) async {
        throw http.ClientException('sin red', request.url);
      }, initial: initial);
      final repository = PocketBaseAuthRepository(ctx.client);

      final user = await repository.restoreSession();

      expect(user, isNotNull);
      expect(user!.displayName, 'En caché');
      expect(ctx.client.authStore.token, validToken);
    });

    test('login guarda token y usuario y normaliza el correo', () async {
      Map<String, dynamic>? sentBody;
      final ctx = createClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/collections/users/auth-with-password');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          'token': validToken,
          'record': recordJson(),
          'meta': <String, dynamic>{},
        });
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      final user = await repository.login(
        email: '  a@example.com ',
        password: 'Password123!',
      );

      expect(sentBody, {
        'identity': 'a@example.com',
        'password': 'Password123!',
      });
      expect(user.id, 'user_a');
      expect(user.displayName, 'Usuario A');
      expect(ctx.client.authStore.token, validToken);
      await pumpEventQueue();
      expect(ctx.store.value, contains(validToken));
    });

    test(
      'login con credenciales inválidas lanza InvalidCredentialsError',
      () async {
        final ctx = createClient((request) async {
          return jsonResponse({
            'code': 400,
            'message': 'Failed to authenticate.',
            'data': <String, dynamic>{},
          }, status: 400);
        });
        final repository = PocketBaseAuthRepository(ctx.client);

        await expectLater(
          repository.login(email: 'a@example.com', password: 'mal'),
          throwsA(isA<InvalidCredentialsError>()),
        );
        expect(ctx.client.authStore.token, isEmpty);
      },
    );

    test('login sin conexión lanza OfflineError', () async {
      final ctx = createClient((request) async {
        throw http.ClientException('sin red', request.url);
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      await expectLater(
        repository.login(email: 'a@example.com', password: 'Password123!'),
        throwsA(isA<OfflineError>()),
      );
    });

    test('register envía datos normalizados y guarda la sesión', () async {
      Map<String, dynamic>? sentBody;
      final ctx = createClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/seraph/register');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          'token': validToken,
          'record': recordJson(id: 'user_b', email: 'b@example.com'),
          'meta': <String, dynamic>{},
        });
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      final user = await repository.register(
        email: ' b@example.com ',
        password: 'Password123!',
        displayName: ' Usuario B ',
        publicId: ' Usuario_B ',
      );

      expect(sentBody, {
        'email': 'b@example.com',
        'password': 'Password123!',
        'display_name': 'Usuario B',
        'public_id': 'usuario_b',
      });
      expect(user.id, 'user_b');
      expect(ctx.client.authStore.token, validToken);
      await pumpEventQueue();
      expect(ctx.store.value, contains(validToken));
    });

    test('register con código envía la invitación normalizada', () async {
      Map<String, dynamic>? sentBody;
      final ctx = createClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/seraph/register');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          'token': validToken,
          'record': recordJson(id: 'user_b', email: 'b@example.com'),
          'meta': <String, dynamic>{},
        });
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      await repository.register(
        email: 'b@example.com',
        password: 'Password123!',
        displayName: 'Usuario B',
        publicId: 'usuario_b',
        invitationCode: ' 482 910 375 ',
      );

      expect(sentBody?['invitation_code'], '482910375');
    });

    test('register rechazado expone el mensaje seguro del servidor', () async {
      final ctx = createClient((request) async {
        return jsonResponse({
          'code': 400,
          'message': 'El identificador público ya está en uso.',
          'data': <String, dynamic>{},
        }, status: 400);
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      await expectLater(
        repository.register(
          email: 'b@example.com',
          password: 'Password123!',
          displayName: 'Usuario B',
          publicId: 'usuario_b',
        ),
        throwsA(
          isA<ValidationError>().having(
            (error) => error.userMessage,
            'userMessage',
            'El identificador público ya está en uso.',
          ),
        ),
      );
      expect(ctx.client.authStore.token, isEmpty);
    });

    test('register con límite de intentos lanza RateLimitedError', () async {
      final ctx = createClient((request) async {
        return jsonResponse({
          'code': 429,
          'message': 'Demasiados intentos. Espera unos minutos.',
          'data': <String, dynamic>{},
        }, status: 429);
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      await expectLater(
        repository.register(
          email: 'b@example.com',
          password: 'Password123!',
          displayName: 'Usuario B',
          publicId: 'usuario_b',
        ),
        throwsA(
          isA<RateLimitedError>().having(
            (error) => error.userMessage,
            'userMessage',
            'Demasiados intentos. Espera unos minutos.',
          ),
        ),
      );
    });

    test('timeout en login lanza TimeoutError', () async {
      final ctx = createClient((request) async {
        throw TimeoutException('agotado');
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      await expectLater(
        repository.login(email: 'a@example.com', password: 'Password123!'),
        throwsA(isA<TimeoutError>()),
      );
    });

    test(
      'updateProfile actualiza solo nombre y biografía y refresca sesión',
      () async {
        final initial = jsonEncode({
          'token': validToken,
          'model': recordJson(),
        });
        Map<String, dynamic>? sentBody;
        final ctx = createClient((request) async {
          expect(request.method, 'PATCH');
          expect(request.url.path, '/api/collections/users/records/user_a');
          expect(request.headers['Authorization'], validToken);
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse(
            recordJson(displayName: 'Ana Editada', bio: 'Nueva biografía'),
          );
        }, initial: initial);
        final repository = PocketBaseAuthRepository(ctx.client);

        final user = await repository.updateProfile(
          displayName: ' Ana Editada ',
          bio: ' Nueva biografía ',
        );

        expect(sentBody, {
          'display_name': 'Ana Editada',
          'bio': 'Nueva biografía',
        });
        expect(user.displayName, 'Ana Editada');
        expect(user.bio, 'Nueva biografía');
        expect(
          ctx.client.authStore.record?.get<String>('display_name'),
          'Ana Editada',
        );
        expect(
          ctx.client.authStore.record?.get<String>('bio'),
          'Nueva biografía',
        );
      },
    );

    test('updateProfile sin sesión lanza SessionExpiredError', () async {
      final ctx = createClient((request) async {
        fail('No debe llamar al servidor sin sesión.');
      });
      final repository = PocketBaseAuthRepository(ctx.client);

      await expectLater(
        repository.updateProfile(displayName: 'Ana', bio: ''),
        throwsA(isA<SessionExpiredError>()),
      );
    });

    test('logout limpia el almacén y la persistencia', () async {
      final initial = jsonEncode({'token': validToken, 'model': recordJson()});
      final ctx = createClient(
        (request) async => jsonResponse({}),
        initial: initial,
      );
      final repository = PocketBaseAuthRepository(ctx.client);

      expect(ctx.client.authStore.token, validToken);
      await repository.logout();

      expect(ctx.client.authStore.token, isEmpty);
      await pumpEventQueue();
      expect(ctx.store.value, isNull);
    });
  });
}
