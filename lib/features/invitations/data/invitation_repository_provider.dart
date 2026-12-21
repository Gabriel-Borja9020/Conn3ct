import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/pocketbase_provider.dart';
import 'pocketbase_invitation_repository.dart';
import '../domain/invitation_repository.dart';

/// Repositorio de invitaciones sobre el cliente compartido de PocketBase.
final invitationRepositoryProvider = Provider<InvitationRepository>((ref) {
  return PocketBaseInvitationRepository(ref.watch(pocketBaseProvider));
});
