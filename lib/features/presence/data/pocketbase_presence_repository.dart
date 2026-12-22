import 'dart:async';

import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/network/pocketbase_error_mapper.dart';
import '../domain/presence_repository.dart';
import '../domain/user_presence.dart';

class PocketBasePresenceRepository implements PresenceRepository {
  const PocketBasePresenceRepository(this._client);

  final PocketBase _client;

  @override
  Future<DateTime> heartbeat({required bool active}) async {
    try {
      final response = await _client
          .send<Map<String, dynamic>>(
            '/api/seraph/presence',
            method: 'POST',
            body: {'active': active},
          )
          .timeout(const Duration(seconds: 8));
      final serverTime = DateTime.tryParse('${response['server_time']}');
      if (serverTime == null) {
        throw const UnexpectedError();
      }
      return serverTime;
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<List<UserPresence>> presences() async {
    try {
      final records = await _client.collection('presence').getFullList();
      return records.map(_map).nonNulls.toList(growable: false);
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<Future<void> Function()> subscribe(
    void Function(UserPresence presence) onChanged,
  ) async {
    try {
      return await _client.collection('presence').subscribe('*', (event) {
        final record = event.record;
        final presence = record == null ? null : _map(record);
        if (presence != null && event.action != 'delete') {
          onChanged(presence);
        }
      });
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  void openRealtime({
    required void Function() onConnected,
    required void Function() onDisconnected,
  }) {
    final realtime = _client.realtime;
    realtime.onDisconnect = null;
    // Tras una caída de red el canal anterior puede parecer abierto durante
    // minutos: se cierra y se crea otro en lugar de esperar a que caduque.
    unawaited(
      realtime
          .unsubscribe()
          .then((_) {
            realtime.onDisconnect = (_) => onDisconnected();
            return realtime.subscribe('PB_CONNECT', (_) => onConnected());
          })
          .then<void>((_) {}, onError: (_) => onDisconnected()),
    );
  }

  @override
  void closeRealtime() {
    _client.realtime.onDisconnect = null;
    unawaited(_client.realtime.unsubscribe().catchError((_) {}));
  }

  UserPresence? _map(RecordModel record) {
    final lastSeen = DateTime.tryParse(record.getStringValue('last_seen_at'));
    if (lastSeen == null) {
      return null;
    }
    return UserPresence(
      userId: record.getStringValue('user'),
      lastSeenAt: lastSeen,
      lastActiveAt: DateTime.tryParse(record.getStringValue('last_active_at')),
    );
  }
}
