import 'package:http/http.dart' as http;

/// Cliente HTTP que limita la espera de la respuesta del servidor.
///
/// El SDK de PocketBase no define un tiempo máximo: sin él, una red caída deja
/// las operaciones pendientes de forma indefinida. Solo limita la llegada de
/// las cabeceras, por lo que no corta las suscripciones en tiempo real.
class TimeoutClient extends http.BaseClient {
  TimeoutClient([
    http.Client? inner,
    this.timeout = const Duration(seconds: 30),
  ]) : _inner = inner ?? http.Client();

  final http.Client _inner;
  final Duration timeout;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _inner.send(request).timeout(timeout);

  @override
  void close() => _inner.close();
}
