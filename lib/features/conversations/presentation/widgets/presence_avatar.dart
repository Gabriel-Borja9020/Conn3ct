import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/user_avatar.dart';
import '../../../../design/seraph_design.dart';
import '../../../presence/domain/user_presence.dart';
import '../../../presence/presentation/presence_controller.dart';
import '../../domain/conversation_models.dart';

/// Foto de la otra persona con su estado de presencia.
class PresenceAvatar extends ConsumerWidget {
  const PresenceAvatar({super.key, required this.conversation});

  final ConversationRecord conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presence = ref.watch(presenceViewProvider(conversation.peerId));
    final avatar = UserAvatar(
      name: conversation.title,
      imageUrl: conversation.peerAvatarUrl,
    );
    if (presence.status == PresenceStatus.unknown) {
      return avatar;
    }
    return Tooltip(
      message: presence.label,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: switch (presence.status) {
                  PresenceStatus.connected => const Color(0xff2e9e62),
                  PresenceStatus.idle => const Color(0xffe0a100),
                  _ => const Color(0xff9aa9ae),
                },
                border: Border.all(color: SeraphDesign.paper, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
