/// Datos de un mensaje para ordenar y presentar el historial.
class Message {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    required this.created,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final DateTime created;

  factory Message.fromRecord(Map<String, Object?> record) {
    return Message(
      id: record['id'] as String,
      conversationId: record['conversation'] as String,
      senderId: record['sender'] as String,
      content: record['content'] as String,
      created: DateTime.parse(record['created'] as String).toUtc(),
    );
  }
}

/// Cursor exclusivo para continuar hacia mensajes anteriores.
class MessageCursor {
  const MessageCursor(this.created, this.id);

  final DateTime created;
  final String id;
}

class MessagePage {
  const MessagePage(this.messages, this.nextCursor);

  final List<Message> messages;
  final MessageCursor? nextCursor;
}

/// Ordena un conjunto de mensajes ya disponible, del más reciente al más antiguo.
/// La obtención de registros y sus permisos quedan fuera de este módulo.
MessagePage messagePage(
  Iterable<Message> messages, {
  int limit = 50,
  MessageCursor? before,
}) {
  if (limit < 1) throw ArgumentError.value(limit, 'limit');
  final ordered =
      messages.where((message) {
        if (before == null) return true;
        final dateOrder = message.created.compareTo(before.created);
        return dateOrder < 0 ||
            (dateOrder == 0 && message.id.compareTo(before.id) < 0);
      }).toList()..sort((a, b) {
        final dateOrder = b.created.compareTo(a.created);
        return dateOrder != 0 ? dateOrder : b.id.compareTo(a.id);
      });
  final page = ordered.take(limit).toList(growable: false);
  final last = page.isEmpty ? null : page.last;
  return MessagePage(
    List.unmodifiable(page),
    ordered.length > limit && last != null
        ? MessageCursor(last.created, last.id)
        : null,
  );
}
