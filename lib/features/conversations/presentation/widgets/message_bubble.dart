import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/date_labels.dart';
import '../../../../design/seraph_design.dart';
import '../../domain/conversation_models.dart';

const _quickReactions = <(String, String)>[
  ('👍', 'Me gusta'),
  ('❤️', 'Me encanta'),
  ('😂', 'Me divierte'),
  ('😮', 'Me sorprende'),
  ('😢', 'Me entristece'),
  ('🙏', 'Gracias'),
];

/// Mensaje con su hora, reacciones, fijado y menú de acciones.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.currentUserId,
    required this.nameOf,
    required this.busy,
    required this.onReact,
    required this.onTogglePin,
  });

  final MessageRecord message;
  final String currentUserId;

  /// Nombre visible de quien reaccionó.
  final String Function(String userId) nameOf;
  final bool busy;
  final ValueChanged<String> onReact;
  final VoidCallback onTogglePin;

  void _showReactions(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reacciones'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in message.reactions.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text(
                    entry.key,
                    style: const TextStyle(fontSize: 22),
                  ),
                  title: Text(entry.value.map(nameOf).join(', ')),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final created = message.created;
    final mine = currentUserId.isNotEmpty && message.senderId == currentUserId;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: mine ? const Color(0xffd9f2ee) : Colors.white,
          border: Border.all(color: SeraphDesign.line),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(message.content),
                  ),
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  key: ValueKey('message-menu-${message.id}'),
                  tooltip: 'Opciones del mensaje',
                  enabled: !busy,
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  onSelected: (value) {
                    if (value == 'pin') {
                      onTogglePin();
                    } else if (value == 'reactions') {
                      _showReactions(context);
                    } else {
                      onReact(value);
                    }
                  },
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.more_horiz),
                  itemBuilder: (context) => [
                    for (final reaction in _quickReactions)
                      PopupMenuItem<String>(
                        value: reaction.$1,
                        child: Row(
                          children: [
                            Text(
                              reaction.$1,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 10),
                            Text(reaction.$2),
                          ],
                        ),
                      ),
                    const PopupMenuDivider(),
                    if (message.reactions.isNotEmpty)
                      const PopupMenuItem<String>(
                        value: 'reactions',
                        child: Row(
                          children: [
                            Icon(Icons.people_outline, size: 18),
                            SizedBox(width: 10),
                            Text('Ver reacciones'),
                          ],
                        ),
                      ),
                    PopupMenuItem<String>(
                      value: 'pin',
                      child: Row(
                        children: [
                          Icon(
                            message.pinned
                                ? Icons.push_pin_outlined
                                : Icons.push_pin,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            message.pinned ? 'Dejar de fijar' : 'Fijar mensaje',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (message.pinned)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.push_pin,
                      size: 14,
                      color: SeraphDesign.ocean,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Fijado',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: SeraphDesign.ocean,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            if (message.reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in message.reactions.entries)
                      if (entry.value.isNotEmpty)
                        ActionChip(
                          key: ValueKey('reaction-${message.id}-${entry.key}'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor:
                              message.hasUserReaction(entry.key, currentUserId)
                              ? const Color(0xffc2ebe4)
                              : SeraphDesign.paper,
                          onPressed: busy ? null : () => onReact(entry.key),
                          tooltip: entry.value.map(nameOf).join(', '),
                          label: Text('${entry.key} ${entry.value.length}'),
                        ),
                  ],
                ),
              ),
            if (created != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 6),
                child: Text(
                  timeLabel(created),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: SeraphDesign.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
