import 'issued_invitation.dart';

/// Contrato para emitir invitaciones personales desde el servidor central.
abstract interface class InvitationRepository {
  /// Solicita al servidor una invitación nueva para el usuario autenticado.
  ///
  /// El servidor genera el código aleatorio de 9 dígitos, guarda solo su hash
  /// y fija una caducidad de 24 horas.
  Future<IssuedInvitation> createInvitation();
}
