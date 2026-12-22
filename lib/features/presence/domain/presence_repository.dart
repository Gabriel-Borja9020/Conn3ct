import 'user_presence.dart';

/// Contrato de presencia y vigilancia de la conexión con el servidor.
abstract interface class PresenceRepository {
  /// Informa de que la aplicación sigue abierta y devuelve la hora del
  /// servidor. [active] indica si hubo interacción reciente.
  Future<DateTime> heartbeat({required bool active});

  /// Presencia propia y de los contactos.
  Future<List<UserPresence>> presences();

  Future<Future<void> Function()> subscribe(
    void Function(UserPresence presence) onChanged,
  );

  /// Abre un canal de tiempo real nuevo y descarta el anterior con todas sus
  /// suscripciones. [onConnected] se invoca en cada conexión o reconexión y
  /// [onDisconnected] cuando el canal se corta.
  void openRealtime({
    required void Function() onConnected,
    required void Function() onDisconnected,
  });

  void closeRealtime();
}
