import 'package:seraph_conn3ct/features/presence/domain/presence_repository.dart';
import 'package:seraph_conn3ct/features/presence/domain/user_presence.dart';

/// Presencia en memoria con caídas del servidor controlables.
class FakePresenceRepository implements PresenceRepository {
  Object? heartbeatError;
  List<UserPresence> known = [];
  final beats = <bool>[];
  int channelsOpened = 0;

  void Function(UserPresence presence)? onPresence;
  void Function()? onConnected;
  void Function()? onDisconnected;

  @override
  Future<DateTime> heartbeat({required bool active}) async {
    beats.add(active);
    final failure = heartbeatError;
    if (failure != null) {
      throw failure;
    }
    return DateTime.now();
  }

  @override
  Future<List<UserPresence>> presences() async => known;

  @override
  Future<Future<void> Function()> subscribe(
    void Function(UserPresence presence) onChanged,
  ) async {
    onPresence = onChanged;
    return () async {};
  }

  @override
  void openRealtime({
    required void Function() onConnected,
    required void Function() onDisconnected,
  }) {
    channelsOpened++;
    this.onConnected = onConnected;
    this.onDisconnected = onDisconnected;
  }

  @override
  void closeRealtime() {
    onConnected = null;
    onDisconnected = null;
  }
}
