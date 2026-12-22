String _string(Object? value) => value is String ? value : '';

DateTime? _date(Object? value) => DateTime.tryParse(_string(value))?.toLocal();

class ConversationRecord {
  const ConversationRecord(
    this.id,
    this.lastActivity, {
    this.peerId = '',
    this.peerPublicId = '',
    this.peerName = '',
    this.peerAvatarUrl = '',
    this.lastMessage = '',
  });

  final String id;
  final DateTime? lastActivity;
  final String peerId;
  final String peerPublicId;
  final String peerName;
  final String peerAvatarUrl;
  final String lastMessage;

  /// Nombre visible de la otra persona o identificador de la conversación.
  String get title => peerName.isNotEmpty ? peerName : 'Conversación $id';
}

class MessageRecord {
  const MessageRecord(
    this.id,
    this.senderId,
    this.content, {
    this.created,
    this.pinned = false,
    this.pinnedAt,
    this.reactions = const {},
  });

  factory MessageRecord.fromJson(Map<String, dynamic> json) => MessageRecord(
    _string(json['id']),
    _string(json['sender']),
    _string(json['content']),
    created: _date(json['created']),
    pinned: json['pinned'] == true,
    pinnedAt: _date(json['pinned_at']),
    reactions: parseReactions(json['reactions']),
  );

  final String id;
  final String senderId;
  final String content;
  final DateTime? created;
  final bool pinned;
  final DateTime? pinnedAt;

  /// Mapa emoji -> identificadores de usuarios que reaccionaron.
  final Map<String, List<String>> reactions;

  bool hasUserReaction(String emoji, String userId) =>
      (reactions[emoji] ?? const <String>[]).contains(userId);

  /// Añade o quita solo la reacción de [userId], sin tocar las demás.
  MessageRecord withReaction(String emoji, String userId, bool present) {
    final users = [
      ...?reactions[emoji]?.where((id) => id != userId),
      if (present) userId,
    ];
    final updated = {...reactions, emoji: users};
    if (users.isEmpty) {
      updated.remove(emoji);
    }
    return MessageRecord(
      id,
      senderId,
      content,
      created: created,
      pinned: pinned,
      pinnedAt: pinnedAt,
      reactions: updated,
    );
  }

  MessageRecord withPinned(bool value) => MessageRecord(
    id,
    senderId,
    content,
    created: created,
    pinned: value,
    pinnedAt: value ? pinnedAt ?? DateTime.now() : null,
    reactions: reactions,
  );

  /// Orden cronológico estable: fecha de creación y, si coincide, id.
  static int compare(MessageRecord a, MessageRecord b) {
    final first = a.created;
    final second = b.created;
    if (first != null && second != null) {
      final byDate = first.compareTo(second);
      if (byDate != 0) {
        return byDate;
      }
    } else if (first != null || second != null) {
      return first == null ? -1 : 1;
    }
    return a.id.compareTo(b.id);
  }

  static Map<String, List<String>> parseReactions(Object? raw) {
    if (raw is! Map) {
      return const {};
    }
    final result = <String, List<String>>{};
    raw.forEach((key, value) {
      if (key is! String || key.isEmpty || value is! List) {
        return;
      }
      final users = value
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toList(growable: false);
      if (users.isNotEmpty) {
        result[key] = users;
      }
    });
    return result;
  }
}

class RecordsPage<T> {
  const RecordsPage(this.items, {required this.hasMore});

  final List<T> items;
  final bool hasMore;
}
