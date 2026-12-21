/// Invitación recién emitida por el servidor.
///
/// El código en claro solo se recibe una vez al crearla; la aplicación no lo
/// guarda ni lo registra en logs. El servidor almacena únicamente su hash y la
/// fecha de caducidad (24 horas).
class IssuedInvitation {
  const IssuedInvitation({
    required this.id,
    required this.code,
    required this.expiresAt,
  });

  final String id;
  final String code;
  final DateTime expiresAt;
}
