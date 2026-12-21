import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Contrato de persistencia de la sesión.
///
/// El contenido almacenado es el estado serializado del `AuthStore` de
/// PocketBase (token + registro). Nunca debe registrarse en logs.
abstract interface class SessionStore {
  Future<String?> read();

  Future<void> write(String data);

  Future<void> clear();
}

/// Persistencia de la sesión mediante el almacenamiento seguro de la
/// plataforma (Keystore en Android, Credential Manager/DPAPI en Windows),
/// conforme a SECURITY.md §2 y §8.
class SecureSessionStore implements SessionStore {
  SecureSessionStore([
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  ]) : _storage = storage;

  static const String storageKey = 'seraph_conn3ct.session';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: storageKey);

  @override
  Future<void> write(String data) =>
      _storage.write(key: storageKey, value: data);

  @override
  Future<void> clear() => _storage.delete(key: storageKey);
}

/// Proveedor del almacén de sesión. En `main` se sobrescribe con una instancia
/// ya inicializada; las pruebas pueden sustituirlo por un doble en memoria.
final sessionStoreProvider = Provider<SessionStore>(
  (ref) => SecureSessionStore(),
);
