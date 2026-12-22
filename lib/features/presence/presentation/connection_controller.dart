import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/presence_repository_provider.dart';
import '../domain/presence_repository.dart';

enum ServerLink { inactive, connecting, online, offline }

/// Conexión propia con el servidor.
class ServerConnection {
  const ServerConnection({
    this.link = ServerLink.inactive,
    this.session = 0,
    this.clockOffset = Duration.zero,
  });

  final ServerLink link;

  /// Aumenta cada vez que se abre el canal de tiempo real. Quien muestre datos
  /// remotos debe volver a suscribirse y recuperar lo perdido al cambiar.
  final int session;

  /// Diferencia entre el reloj del servidor y el local.
  final Duration clockOffset;

  DateTime get serverNow => DateTime.now().add(clockOffset);

  ServerConnection copyWith({
    ServerLink? link,
    int? session,
    Duration? clockOffset,
  }) => ServerConnection(
    link: link ?? this.link,
    session: session ?? this.session,
    clockOffset: clockOffset ?? this.clockOffset,
  );
}

/// Tiempos del latido.
const heartbeatInterval = Duration(seconds: 25);
const heartbeatRetryInterval = Duration(seconds: 5);
const idleAfter = Duration(minutes: 2);

final connectionControllerProvider =
    NotifierProvider<ConnectionController, ServerConnection>(
      ConnectionController.new,
    );

/// Mantiene el latido de presencia mientras hay sesión y deduce de él si el
/// servidor es accesible, con independencia del estado del Wi-Fi.
class ConnectionController extends Notifier<ServerConnection> {
  late PresenceRepository _repository;
  Timer? _timer;
  bool _beating = false;
  bool _foreground = true;
  int _generation = 0;
  DateTime _lastInteraction = DateTime.now();

  @override
  ServerConnection build() {
    final userId = ref.watch(
      authControllerProvider.select(
        (auth) => auth is AuthAuthenticated ? auth.user.id : null,
      ),
    );
    final generation = ++_generation;
    if (userId == null) {
      return const ServerConnection();
    }

    _repository = ref.watch(presenceRepositoryProvider);
    _beating = false;
    _foreground = true;
    _lastInteraction = DateTime.now();
    final repository = _repository;
    final lifecycle = AppLifecycleListener(
      onHide: () => _setForeground(false),
      onShow: () => _setForeground(true),
    );
    ref.onDispose(() {
      _generation++;
      _timer?.cancel();
      lifecycle.dispose();
      repository.closeRealtime();
    });
    Future<void>.microtask(() {
      if (generation == _generation) {
        _openRealtime();
        unawaited(_beat());
      }
    });
    return const ServerConnection(link: ServerLink.connecting);
  }

  bool get _active =>
      _foreground && DateTime.now().difference(_lastInteraction) < idleAfter;

  /// Registra una interacción de la persona con la aplicación.
  void registerInteraction() {
    final wasActive = _active;
    _lastInteraction = DateTime.now();
    if (!wasActive && _active) {
      unawaited(_beat());
    }
  }

  /// Comprueba la conexión de inmediato.
  void checkNow() => unawaited(_beat());

  void _setForeground(bool value) {
    _foreground = value;
    if (value) {
      _lastInteraction = DateTime.now();
    }
    unawaited(_beat());
  }

  void _openRealtime() {
    final generation = _generation;
    _repository.openRealtime(
      onConnected: () {
        if (generation == _generation) {
          state = state.copyWith(session: state.session + 1);
        }
      },
      onDisconnected: () {
        if (generation == _generation) {
          unawaited(_beat());
        }
      },
    );
  }

  Future<void> _beat() async {
    if (_beating || state.link == ServerLink.inactive) {
      return;
    }
    final generation = _generation;
    _beating = true;
    _timer?.cancel();
    var reachable = true;
    Duration? offset;
    try {
      final serverTime = await _repository.heartbeat(active: _active);
      offset = serverTime.difference(DateTime.now());
    } on SessionExpiredError {
      if (generation == _generation) {
        ref.read(authControllerProvider.notifier).expireSession();
      }
      return;
    } on AppError catch (error) {
      // Cualquier otra respuesta de error demuestra que el servidor contesta.
      reachable = error is! OfflineError && error is! TimeoutError;
    }
    if (generation != _generation) {
      return;
    }
    _beating = false;
    if (reachable && state.link == ServerLink.offline) {
      _openRealtime();
    }
    state = state.copyWith(
      link: reachable ? ServerLink.online : ServerLink.offline,
      clockOffset: offset,
    );
    _timer = Timer(
      reachable ? heartbeatInterval : heartbeatRetryInterval,
      () => unawaited(_beat()),
    );
  }
}
