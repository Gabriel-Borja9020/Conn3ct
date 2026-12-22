/// Disponibilidad de una persona según sus latidos en el servidor.
enum PresenceStatus {
  /// Tiene la aplicación abierta y la ha usado hace poco.
  connected,

  /// Tiene la aplicación abierta, pero sin interacción reciente.
  idle,

  /// Ninguno de sus dispositivos envía latidos.
  offline,

  /// No se puede saber (sin datos o sin conexión propia con el servidor).
  unknown,
}

class UserPresence {
  const UserPresence({
    required this.userId,
    required this.lastSeenAt,
    this.lastActiveAt,
  });

  /// Margen sin latidos antes de dar a alguien por desconectado. Equivale a
  /// perder tres latidos seguidos.
  static const expiry = Duration(seconds: 75);

  final String userId;
  final DateTime lastSeenAt;
  final DateTime? lastActiveAt;

  /// Estado en el instante [serverNow], medido con el reloj del servidor.
  PresenceStatus statusAt(DateTime serverNow) {
    if (serverNow.difference(lastSeenAt) > expiry) {
      return PresenceStatus.offline;
    }
    final active = lastActiveAt;
    return active != null && serverNow.difference(active) <= expiry
        ? PresenceStatus.connected
        : PresenceStatus.idle;
  }
}
