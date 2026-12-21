import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/network/pocketbase_error_mapper.dart';
import '../domain/invitation_repository.dart';
import '../domain/issued_invitation.dart';

/// Implementación de [InvitationRepository] sobre la ruta autenticada
/// `POST /api/seraph/invitations/create`.
///
/// La identidad del emisor la deriva el servidor desde la sesión; el cliente
/// no envía propietario, caducidad ni código.
class PocketBaseInvitationRepository implements InvitationRepository {
  PocketBaseInvitationRepository(this._client);

  final PocketBase _client;

  @override
  Future<IssuedInvitation> createInvitation() async {
    try {
      final response = await _client.send<Map<String, dynamic>>(
        '/api/seraph/invitations/create',
        method: 'POST',
      );

      final id = response['id'];
      final code = response['code'];
      final rawExpiresAt = response['expires_at'];
      final expiresAt = rawExpiresAt is String
          ? DateTime.tryParse(rawExpiresAt)
          : null;

      if (id is! String ||
          id.isEmpty ||
          code is! String ||
          !RegExp(r'^[0-9]{9}$').hasMatch(code) ||
          expiresAt == null) {
        throw const UnexpectedError();
      }

      return IssuedInvitation(
        id: id,
        code: code,
        expiresAt: expiresAt.toLocal(),
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }
}
