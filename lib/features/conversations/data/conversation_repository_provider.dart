import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/pocketbase_provider.dart';
import '../domain/conversation_repository.dart';
import 'pocketbase_conversation_repository.dart';

final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return PocketBaseConversationRepository(ref.watch(pocketBaseProvider));
});
