import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/pocketbase_provider.dart';
import '../domain/auth_repository.dart';
import 'pocketbase_auth_repository.dart';

/// Proveedor del repositorio de autenticación.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return PocketBaseAuthRepository(ref.watch(pocketBaseProvider));
});
