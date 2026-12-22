import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_labels.dart';
import '../data/presence_repository_provider.dart';
import '../domain/user_presence.dart';
import 'connection_controller.dart';

/// Presencia conocida de cada contacto.
final presenceControllerProvider =
    NotifierProvider.autoDispose<PresenceController, Map<String, UserPresence>>(
      PresenceController.new,
    );

class PresenceController extends Notifier<Map<String, UserPresence>> {
  Future<void> Function()? _unsubscribe;

  @override
  Map<String, UserPresence> build() {
    // La caducidad depende del paso del tiempo, no solo de los eventos.
    final ticker = Timer.periodic(
      const Duration(seconds: 15),
      (_) => state = {...state},
    );
    ref.onDispose(() {
      ticker.cancel();
      _cancel();
    });
    ref.listen(
      connectionControllerProvider.select((connection) => connection.session),
      (_, _) => unawaited(_sync()),
    );
    Future<void>.microtask(() {
      if (ref.mounted) {
        unawaited(_sync());
      }
    });
    return const {};
  }

  void _cancel() {
    final unsubscribe = _unsubscribe;
    _unsubscribe = null;
    if (unsubscribe != null) {
      unawaited(unsubscribe().catchError((_) {}));
    }
  }

  void _apply(UserPresence presence) {
    if (!ref.mounted) {
      return;
    }
    final known = state[presence.userId];
    if (known == null || !presence.lastSeenAt.isBefore(known.lastSeenAt)) {
      state = {...state, presence.userId: presence};
    }
  }

  Future<void> _sync() async {
    final repository = ref.read(presenceRepositoryProvider);
    _cancel();
    unawaited(_subscribe());
    try {
      (await repository.presences()).forEach(_apply);
    } catch (_) {
      // Sin datos la presencia se muestra como no disponible; el siguiente
      // canal de tiempo real vuelve a sincronizar.
    }
  }

  Future<void> _subscribe() async {
    try {
      final unsubscribe = await ref
          .read(presenceRepositoryProvider)
          .subscribe(_apply);
      if (!ref.mounted) {
        await unsubscribe().catchError((_) {});
        return;
      }
      _cancel();
      _unsubscribe = unsubscribe;
    } catch (_) {
      // Se reintenta al abrirse el siguiente canal de tiempo real.
    }
  }
}

/// Estado y texto de presencia listos para mostrar.
typedef PresenceView = ({PresenceStatus status, String label});

final presenceViewProvider = Provider.autoDispose.family<PresenceView, String>((
  ref,
  userId,
) {
  final known = ref.watch(presenceControllerProvider)[userId];
  final connection = ref.watch(connectionControllerProvider);
  if (known == null || connection.link == ServerLink.offline) {
    return (
      status: PresenceStatus.unknown,
      label: connection.link == ServerLink.offline
          ? 'Estado no disponible'
          : 'Sin actividad registrada',
    );
  }
  final now = connection.serverNow;
  final status = known.statusAt(now);
  final active = known.lastActiveAt ?? known.lastSeenAt;
  final last = 'activo por última vez ${lastActivityLabel(active, now)}';
  return (
    status: status,
    label: switch (status) {
      PresenceStatus.connected => 'Conectado',
      PresenceStatus.idle => 'Inactivo · $last',
      _ => 'Desconectado · $last',
    },
  );
});
