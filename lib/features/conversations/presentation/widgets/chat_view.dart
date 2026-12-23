import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/date_labels.dart';
import '../../../../design/seraph_design.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../presence/presentation/presence_controller.dart';
import '../../domain/conversation_models.dart';
import '../chat_controller.dart';
import 'load_retry.dart';
import 'message_bubble.dart';
import 'message_composer.dart';
import 'pinned_messages.dart';
import 'presence_avatar.dart';

/// Conversación abierta: cabecera, fijados, historial y redacción.
class ChatView extends ConsumerWidget {
  const ChatView({super.key, required this.conversation, this.onBack});

  final ConversationRecord conversation;

  /// Vuelve a la lista en pantallas estrechas.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = chatControllerProvider(conversation.id);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final auth = ref.watch(authControllerProvider);
    final currentUserId = auth is AuthAuthenticated ? auth.user.id : '';
    final presence = ref.watch(presenceViewProvider(conversation.peerId));
    final theme = Theme.of(context);

    return Column(
      children: [
        Material(
          color: Colors.white,
          child: ListTile(
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onBack != null)
                  IconButton(
                    tooltip: 'Conversaciones',
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back),
                  ),
                PresenceAvatar(conversation: conversation),
              ],
            ),
            title: Text(
              conversation.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              presence.label,
              key: const ValueKey('peer-presence'),
            ),
          ),
        ),
        const Divider(height: 1),
        PinnedMessages(
          messages: state.pinned,
          busyMessages: state.busyMessages,
          onUnpin: controller.togglePinned,
        ),
        Expanded(
          child: ColoredBox(
            color: SeraphDesign.paper,
            child: CustomPaint(
              painter: const _HistoryBackground(),
              child: _History(
                state: state,
                controller: controller,
                currentUserId: currentUserId,
                conversation: conversation,
              ),
            ),
          ),
        ),
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              state.error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: SeraphDesign.line)),
          ),
          child: MessageComposer(
            sending: state.sending,
            onSend: controller.send,
          ),
        ),
      ],
    );
  }
}

/// A quiet dot pattern echoes the welcome artwork.
class _HistoryBackground extends CustomPainter {
  const _HistoryBackground();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xffdce9e9);
    for (double y = 16; y < size.height; y += 24) {
      for (double x = 16; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HistoryBackground oldDelegate) => false;
}

class _History extends StatelessWidget {
  const _History({
    required this.state,
    required this.controller,
    required this.currentUserId,
    required this.conversation,
  });

  final ChatState state;
  final ChatController controller;
  final String currentUserId;
  final ConversationRecord conversation;

  String _nameOf(String userId) {
    if (userId == currentUserId) {
      return 'Tú';
    }
    return userId == conversation.peerId && conversation.peerName.isNotEmpty
        ? conversation.peerName
        : 'Otra persona';
  }

  @override
  Widget build(BuildContext context) {
    final messages = state.messages;
    if (messages.isEmpty) {
      if (state.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: state.failed
            ? LoadRetry(onRetry: controller.sync)
            : const Text('No hay mensajes disponibles.'),
      );
    }
    final header = state.failed || state.hasOlder;
    final now = DateTime.now();
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 300 && !state.failed) {
          controller.loadOlder();
        }
        return false;
      },
      // Lista invertida: el índice 0 es el mensaje más reciente, abajo.
      child: ListView.builder(
        reverse: true,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: messages.length + (header ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == messages.length) {
            if (state.failed) {
              return LoadRetry(
                onRetry: state.hasOlder
                    ? controller.loadOlder
                    : controller.sync,
              );
            }
            return Center(
              child: TextButton(
                onPressed: state.loading ? null : controller.loadOlder,
                child: const Text('Cargar mensajes anteriores'),
              ),
            );
          }
          final position = messages.length - 1 - index;
          final message = messages[position];
          final created = message.created;
          final previous = position == 0
              ? null
              : messages[position - 1].created;
          final startsDay =
              created != null &&
              (previous == null || !isSameDay(created, previous));
          return Column(
            key: ValueKey(message.id),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (startsDay)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    dayLabel(created, now),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: SeraphDesign.muted),
                  ),
                ),
              MessageBubble(
                message: message,
                currentUserId: currentUserId,
                nameOf: _nameOf,
                busy: state.busyMessages.contains(message.id),
                onReact: (emoji) => controller.toggleReaction(message, emoji),
                onTogglePin: () => controller.togglePinned(message),
              ),
            ],
          );
        },
      ),
    );
  }
}
