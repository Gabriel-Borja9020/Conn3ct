import 'package:flutter_riverpod/flutter_riverpod.dart';

class DemoMessage {
  const DemoMessage(this.text, this.isMine, this.created);

  final String text;
  final bool isMine;
  final DateTime created;
}

class DemoConversation {
  const DemoConversation(this.id, this.name, this.messages);

  final String id;
  final String name;
  final List<DemoMessage> messages;

  DemoConversation withMessage(DemoMessage message) =>
      DemoConversation(id, name, List.unmodifiable([...messages, message]));
}

final demoConversationsProvider =
    NotifierProvider<DemoConversations, List<DemoConversation>>(
      DemoConversations.new,
    );

/// Datos temporales para probar la interfaz del chat.
class DemoConversations extends Notifier<List<DemoConversation>> {
  @override
  List<DemoConversation> build() {
    final today = DateTime.now();
    return [
      DemoConversation('ana', 'Ana', [
        DemoMessage('¡Hola! ¿Cómo va todo?', false, today),
        DemoMessage('¡Muy bien! ¿Y tú?', true, today),
      ]),
      DemoConversation('luis', 'Luis', [
        DemoMessage('Nos vemos mañana.', false, today),
      ]),
    ];
  }

  void send(String conversationId, String text) {
    final content = text.trim();
    if (content.isEmpty) return;
    final message = DemoMessage(content, true, DateTime.now());
    state = [
      for (final conversation in state)
        if (conversation.id == conversationId)
          conversation.withMessage(message)
        else
          conversation,
    ];
  }
}
