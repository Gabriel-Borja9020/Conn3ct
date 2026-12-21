import 'package:seraph_conn3ct/features/invitations/domain/invitation_repository.dart';
import 'package:seraph_conn3ct/features/invitations/domain/issued_invitation.dart';

/// Repositorio de invitaciones simulado para pruebas de interfaz.
class FakeInvitationRepository implements InvitationRepository {
  IssuedInvitation invitation = IssuedInvitation(
    id: 'inv_1',
    code: '123456789',
    expiresAt: DateTime(2030, 1, 2, 15, 4),
  );

  Object? error;
  int calls = 0;

  @override
  Future<IssuedInvitation> createInvitation() async {
    calls++;
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return invitation;
  }
}
