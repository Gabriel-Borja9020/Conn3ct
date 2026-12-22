import 'package:material_ui/material_ui.dart';

import '../../../../design/seraph_design.dart';
import '../../domain/conversation_models.dart';

/// Resumen de los mensajes fijados de la conversación.
class PinnedMessages extends StatelessWidget {
  const PinnedMessages({
    super.key,
    required this.messages,
    required this.busyMessages,
    required this.onUnpin,
  });

  final List<MessageRecord> messages;
  final Set<String> busyMessages;
  final ValueChanged<MessageRecord> onUnpin;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      key: const ValueKey('pinned-messages'),
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      constraints: const BoxConstraints(maxHeight: 160),
      decoration: BoxDecoration(
        color: SeraphDesign.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SeraphDesign.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.push_pin, size: 16, color: SeraphDesign.ocean),
              const SizedBox(width: 6),
              Text(
                'Mensajes fijados',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: SeraphDesign.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final message in messages)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            message.content,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          key: ValueKey('unpin-${message.id}'),
                          tooltip: 'Dejar de fijar',
                          visualDensity: VisualDensity.compact,
                          iconSize: 18,
                          onPressed: busyMessages.contains(message.id)
                              ? null
                              : () => onUnpin(message),
                          icon: const Icon(Icons.push_pin_outlined),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
