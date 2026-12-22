import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';

import '../config/pocketbase_config.dart';
import '../errors/app_error.dart';
import '../storage/server_address_store.dart';
import 'pocketbase_error_mapper.dart';

/// Dirección guardada en este dispositivo, leída antes de iniciar la interfaz.
final savedServerAddressProvider = Provider<String?>((ref) => null);

/// Comprueba que en una dirección responde un servidor PocketBase.
final serverCheckProvider = Provider<Future<void> Function(String address)>((
  ref,
) {
  return (address) async {
    try {
      await PocketBase(address).health
          .check()
          .timeout(const Duration(seconds: 8));
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  };
});

final serverAddressProvider = NotifierProvider<ServerAddressController, String>(
  ServerAddressController.new,
);

/// Dirección del servidor en uso. La del dispositivo prevalece sobre la fijada
/// al compilar, porque la IP de la laptop puede cambiar.
class ServerAddressController extends Notifier<String> {
  @override
  String build() => ref.watch(savedServerAddressProvider) ?? pocketBaseUrl;

  /// Verifica [raw], lo guarda y lo aplica.
  Future<void> change(String raw) async {
    final address = normalizeServerAddress(raw);
    await ref.read(serverCheckProvider)(address);
    await ref.read(serverAddressStoreProvider).write(address);
    if (ref.mounted) {
      state = address;
    }
  }
}

/// Completa el esquema y el puerto habituales: `192.168.1.10` equivale a
/// `http://192.168.1.10:8090`.
String normalizeServerAddress(String raw) {
  final trimmed = raw.trim();
  final uri = Uri.tryParse(
    trimmed.contains('://') ? trimmed : 'http://$trimmed',
  );
  if (uri == null ||
      uri.host.isEmpty ||
      !RegExp(r'^[A-Za-z0-9.\-]+$').hasMatch(uri.host) ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    throw const ValidationError(
      message: 'Escribe una dirección válida, por ejemplo 192.168.1.10.',
    );
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort
        ? uri.port
        : uri.scheme == 'http'
        ? 8090
        : null,
  ).toString();
}
