import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/core/network/server_address.dart';
import 'package:seraph_conn3ct/core/storage/session_store.dart';
import 'package:seraph_conn3ct/features/auth/domain/avatar_image.dart';
import 'package:seraph_conn3ct/features/auth/presentation/auth_controller.dart';
import 'package:seraph_conn3ct/features/conversations/data/conversation_repository_provider.dart';
import 'package:seraph_conn3ct/features/conversations/domain/conversation_models.dart';
import 'package:seraph_conn3ct/features/conversations/presentation/chat_controller.dart';
import 'package:seraph_conn3ct/features/conversations/presentation/conversation_list_controller.dart';
import 'package:seraph_conn3ct/features/presence/domain/user_presence.dart';
import 'package:seraph_conn3ct/features/presence/presentation/connection_controller.dart';
import 'package:seraph_conn3ct/features/presence/presentation/presence_controller.dart';

import 'helpers/auth_fakes.dart';

/// Prueba la aplicación (sin interfaz) contra un PocketBase TEMPORAL.
///
/// Crea cuentas y mensajes, así que solo se ejecuta si se define
/// SERAPH_TEST_SERVER, por ejemplo http://127.0.0.1:8097.
final _server = Platform.environment['SERAPH_TEST_SERVER'];

/// Red entre un dispositivo y el servidor, con cortes controlables.
class _Network {
  _Network(this._listener, this._target) {
    _listener.listen(_accept);
  }

  static Future<_Network> open(Uri target) async =>
      _Network(await ServerSocket.bind('127.0.0.1', 0), target);

  final ServerSocket _listener;
  final Uri _target;
  final _sockets = <Socket>[];

  /// `true` descarta los datos sin cerrar, como un Wi-Fi sin cobertura.
  bool silent = false;
  bool refusing = false;

  String get address => 'http://127.0.0.1:${_listener.port}';

  Future<void> _accept(Socket client) async {
    if (refusing) {
      client.destroy();
      return;
    }
    final server = await Socket.connect(_target.host, _target.port);
    // Una conexión que sufrió el corte silencioso no se recupera.
    var lost = silent;
    void pipe(Socket from, Socket to) {
      _sockets.add(from);
      from.listen(
        (data) {
          lost = lost || silent;
          if (!lost) {
            to.add(data);
          }
        },
        onDone: to.destroy,
        onError: (_) => to.destroy(),
      );
      unawaited(from.done.then<void>((_) {}, onError: (_) {}));
    }

    pipe(client, server);
    pipe(server, client);
  }

  void cut() {
    refusing = true;
    for (final socket in _sockets) {
      socket.destroy();
    }
    _sockets.clear();
  }
}

class _Device {
  _Device(this.network)
    : container = ProviderContainer(
        overrides: [
          savedServerAddressProvider.overrideWithValue(network.address),
          sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
        ],
      );

  final _Network network;
  final ProviderContainer container;
  late final String userId;
  late final String publicId;

  Future<void> register(String name) async {
    publicId = '$name${Random().nextInt(1 << 32).toRadixString(36)}';
    await container
        .read(authControllerProvider.notifier)
        .register(
          email: '$publicId@example.com',
          password: 'clave-de-prueba',
          displayName: name,
          publicId: publicId,
        );
    userId =
        (container.read(authControllerProvider) as AuthAuthenticated).user.id;
    container.listen(connectionControllerProvider, (_, _) {});
    container.listen(conversationListControllerProvider, (_, _) {});
    container.listen(presenceControllerProvider, (_, _) {});
  }

  void openChat(String id) =>
      container.listen(chatControllerProvider(id), (_, _) {});
  ChatState chat(String id) => container.read(chatControllerProvider(id));
  ChatController controller(String id) =>
      container.read(chatControllerProvider(id).notifier);
  ServerLink get link => container.read(connectionControllerProvider).link;
  PresenceStatus statusOf(String id) {
    final connection = container.read(connectionControllerProvider);
    return container
            .read(presenceControllerProvider)[id]
            ?.statusAt(connection.serverNow) ??
        PresenceStatus.unknown;
  }
}

Future<void> _until(
  String what,
  bool Function() condition, {
  int seconds = 12,
}) async {
  final limit = DateTime.now().add(Duration(seconds: seconds));
  while (!condition()) {
    if (DateTime.now().isAfter(limit)) {
      fail('No se cumplió a tiempo: $what');
    }
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Dos dispositivos se sincronizan y se recuperan de los cortes',
    () async {
      HttpOverrides.global = null;
      final target = Uri.parse(_server!);
      expect(target.port, isNot(8090), reason: 'No uses el servidor real.');
      final ana = _Device(await _Network.open(target));
      final luis = _Device(await _Network.open(target));
      addTearDown(ana.container.dispose);
      addTearDown(luis.container.dispose);
      await ana.register('ana');
      await luis.register('luis');
      await _until(
        'ambos en línea',
        () => ana.link == ServerLink.online && luis.link == ServerLink.online,
      );

      // Contacto y conversación nuevos llegan en tiempo real.
      final id =
          (await ana.container
                  .read(conversationRepositoryProvider)
                  .requestConversation(luis.userId))
              .id;
      await _until(
        'Luis recibe la conversación',
        () =>
            luis.container
                .read(conversationListControllerProvider)
                .byId(id)
                ?.peerName ==
            'ana',
      );
      ana.openChat(id);
      luis.openChat(id);
      await _until(
        'chats cargados',
        () => !ana.chat(id).loading && !luis.chat(id).loading,
      );

      // Mensajes, reacciones y fijados en ambos sentidos.
      expect(await ana.controller(id).send('Hola Luis 👋'), isTrue);
      expect(await luis.controller(id).send('Hola Ana'), isTrue);
      await _until(
        'mensajes en ambos',
        () =>
            ana.chat(id).messages.length == 2 &&
            luis.chat(id).messages.length == 2,
      );
      expect(luis.chat(id).messages.first.content, 'Hola Luis 👋');
      expect(luis.chat(id).messages.first.created, isNotNull);
      MessageRecord first(_Device device) => device.chat(id).messages.first;
      await Future.wait([
        ana.controller(id).toggleReaction(first(ana), '👍'),
        luis.controller(id).toggleReaction(first(luis), '👍'),
      ]);
      await _until(
        'reacciones de ambos',
        () => [
          ana,
          luis,
        ].every((device) => first(device).reactions['👍']?.length == 2),
      );
      await luis.controller(id).togglePinned(first(luis));
      await _until('fijado', () => ana.chat(id).pinned.length == 1);
      await ana.controller(id).togglePinned(first(ana));
      await _until('desfijado', () => luis.chat(id).pinned.isEmpty);

      // Foto de perfil.
      await ana.container
          .read(authControllerProvider.notifier)
          .updateAvatar(
            AvatarImage(
              base64Decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9'
                'QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
              ),
            ),
          );
      await luis.container
          .read(conversationListControllerProvider.notifier)
          .refresh();
      final photo = luis.container
          .read(conversationListControllerProvider)
          .byId(id)!
          .peerAvatarUrl;
      final response = await (await HttpClient().getUrl(Uri.parse(photo)))
          .close();
      expect(response.statusCode, 200);
      expect(response.headers.contentType?.primaryType, 'image');

      // Presencia.
      ana.container.read(connectionControllerProvider.notifier).checkNow();
      await _until(
        'Luis ve a Ana conectada',
        () => luis.statusOf(ana.userId) == PresenceStatus.connected,
      );

      // Corte brusco: Ana pierde el servidor; Luis sigue escribiendo.
      ana.network.cut();
      await _until(
        'Ana detecta el corte',
        () => ana.link == ServerLink.offline,
      );
      expect(luis.link, ServerLink.online);
      expect(await ana.controller(id).send('Escrito sin red'), isFalse);
      expect(ana.chat(id).error, const OfflineError().userMessage);
      for (var i = 0; i < 35; i++) {
        expect(await luis.controller(id).send('Durante el corte $i'), isTrue);
      }
      ana.network.refusing = false;
      await _until(
        'Ana recupera lo perdido',
        () =>
            ana.link == ServerLink.online &&
            ana.chat(id).messages.last.content == 'Durante el corte 34',
      );
      expect(await ana.controller(id).send('Escrito sin red'), isTrue);
      await _until(
        'Luis recibe el reenvío',
        () => luis.chat(id).messages.last.content == 'Escrito sin red',
      );
      while (ana.chat(id).hasOlder) {
        await ana.controller(id).loadOlder();
      }
      List<String> ids(_Device device) => [
        for (final message in device.chat(id).messages) message.id,
      ];
      expect(ids(ana), ids(luis));
      expect(ids(ana).toSet(), hasLength(38));

      // Corte silencioso: la conexión parece abierta, pero no llega nada.
      ana.network.silent = true;
      ana.container.read(connectionControllerProvider.notifier).checkNow();
      await _until(
        'Ana detecta el corte silencioso',
        () => ana.link == ServerLink.offline,
      );
      expect(await luis.controller(id).send('Durante el silencio'), isTrue);
      ana.network.silent = false;
      await _until(
        'Ana recupera el mensaje silenciado',
        () => ana.chat(id).messages.last.content == 'Durante el silencio',
        seconds: 20,
      );
      expect(await luis.controller(id).send('Canal nuevo'), isTrue);
      await _until(
        'el canal nuevo entrega eventos',
        () => ana.chat(id).messages.last.content == 'Canal nuevo',
        seconds: 5,
      );
    },
    skip: _server == null ? 'Define SERAPH_TEST_SERVER para ejecutarla.' : null,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
