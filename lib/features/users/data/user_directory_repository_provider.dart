import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/pocketbase_provider.dart';
import 'pocketbase_user_directory_repository.dart';
import '../domain/user_directory_repository.dart';

/// Repositorio de descubrimiento de usuarios sobre el cliente compartido.
final userDirectoryRepositoryProvider = Provider<UserDirectoryRepository>((
  ref,
) {
  return PocketBaseUserDirectoryRepository(ref.watch(pocketBaseProvider));
});
