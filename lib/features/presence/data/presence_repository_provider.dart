import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/pocketbase_provider.dart';
import '../domain/presence_repository.dart';
import 'pocketbase_presence_repository.dart';

final presenceRepositoryProvider = Provider<PresenceRepository>((ref) {
  return PocketBasePresenceRepository(ref.watch(pocketBaseProvider));
});
