import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';

import '../config/pocketbase_config.dart';
import '../storage/session_store.dart';

/// Dirección base configurable al compilar con --dart-define=POCKETBASE_URL=... .
final pocketBaseUrlProvider = Provider<String>((ref) {
  return pocketBaseUrl;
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
  );
  ref.onDispose(client.close);
  return client;
});
