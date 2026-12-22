import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';

import '../storage/session_store.dart';
import 'server_address.dart';
import 'timeout_client.dart';

/// Dirección base del servidor en uso.
final pocketBaseUrlProvider = Provider<String>((ref) {
  return ref.watch(serverAddressProvider);
});

/// Sesión serializada leída del almacenamiento seguro antes de crear el
/// cliente de PocketBase. `null` si no había sesión persistida.
final initialSessionProvider = Provider<String?>((ref) => null);

/// `AuthStore` asíncrono respaldado por [SessionStore].
final authStoreProvider = Provider<AsyncAuthStore>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return AsyncAuthStore(
    save: store.write,
    clear: store.clear,
    initial: ref.watch(initialSessionProvider),
  );
});

/// Cliente compartido por los repositorios de datos.
final pocketBaseProvider = Provider<PocketBase>((ref) {
  final client = PocketBase(
    ref.watch(pocketBaseUrlProvider),
    authStore: ref.watch(authStoreProvider),
    httpClientFactory: TimeoutClient.new,
  );
  ref.onDispose(client.close);
  return client;
});
