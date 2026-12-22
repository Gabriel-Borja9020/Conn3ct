import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/date_labels.dart';
import '../../domain/conversation_models.dart';
import '../conversation_list_controller.dart';
import 'load_retry.dart';
import 'presence_avatar.dart';

class ConversationList extends ConsumerWidget {
  const ConversationList({
    super.key,
    required this.selectedId,
    required this.onSelected,
  });

  final String? selectedId;
  final ValueChanged<ConversationRecord> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(conversationListControllerProvider);
    final controller = ref.read(conversationListControllerProvider.notifier);
    final items = state.items;
    if (items.isEmpty) {
      if (state.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: state.failed
            ? LoadRetry(onRetry: controller.refresh)
            : const Text('No hay conversaciones disponibles.'),
      );
    }
    final footer = state.failed || state.hasMore;
    return ListView.builder(
      itemCount: items.length + (footer ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == items.length) {
          if (state.failed) {
            return LoadRetry(onRetry: controller.refresh);
          }
          return Center(
            child: TextButton(
              onPressed: state.loading ? null : controller.loadMore,
              child: const Text('Cargar más'),
            ),
          );
        }
        final item = items[index];
        final activity = item.lastActivity;
        final now = DateTime.now();
        return Padding(
          key: ValueKey(item.id),
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Material(
            type: MaterialType.transparency,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              tileColor: Colors.white,
              selectedTileColor: const Color(0xffc2ebe4),
              selected: item.id == selectedId,
              leading: PresenceAvatar(conversation: item),
              title: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: item.lastMessage.isEmpty
                  ? null
                  : Text(
                      item.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
              trailing: activity == null
                  ? null
                  : Text(
                      isSameDay(activity, now)
                          ? timeLabel(activity)
                          : dayLabel(activity, now),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
              onTap: () => onSelected(item),
            ),
          ),
        );
      },
    );
  }
}
