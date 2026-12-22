import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistencia de la dirección del servidor elegida en el dispositivo.
class ServerAddressStore {
  const ServerAddressStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'seraph_conn3ct.server';

  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);

  Future<void> write(String address) =>
      _storage.write(key: _key, value: address);
}

final serverAddressStoreProvider = Provider<ServerAddressStore>(
  (ref) => const ServerAddressStore(),
);
