import 'package:seraph_messaging_domain/contacts.dart';
import 'package:seraph_messaging_domain/messaging.dart';
import 'package:test/test.dart';

void main() {
  Message message(String id, String date) => Message.fromRecord({
    'id': id,
    'conversation': 'conversation-1',
    'sender': 'user-1',
    'content': 'Texto $id',
    'created': date,
  });

  test('ordena por fecha e ID y continúa sin repetir mensajes', () {
    final messages = [
      message('a', '2026-01-01 12:00:00.000Z'),
      message('c', '2026-01-02 12:00:00.000Z'),
      message('b', '2026-01-02 12:00:00.000Z'),
    ];
    final first = messagePage(messages, limit: 2);
    expect(first.messages.map((m) => m.id), ['c', 'b']);
    expect(first.nextCursor, isNotNull);
    final second = messagePage(messages, limit: 2, before: first.nextCursor);
    expect(second.messages.map((m) => m.id), ['a']);
    expect(second.nextCursor, isNull);
  });

  test('maneja un historial vacío y límites inválidos', () {
    expect(messagePage([]).messages, isEmpty);
    expect(messagePage([]).nextCursor, isNull);
    expect(() => messagePage([], limit: 0), throwsArgumentError);
  });

  test('convierte fechas del registro a UTC', () {
    final result = message('a', '2026-01-01T12:00:00-06:00');
    expect(result.created, DateTime.utc(2026, 1, 1, 18));
    expect(result.conversationId, 'conversation-1');
  });

  test('calcula amigos en común en ambos sentidos sin duplicados', () {
    const contacts = [
      Contact('ana', 'luis'),
      Contact('eva', 'ana'),
      Contact('luis', 'eva'),
      Contact('eva', 'luis'),
      Contact('ana', 'sol'),
    ];
    expect(mutualContacts(contacts, 'ana', 'luis'), ['eva']);
    expect(mutualContacts(contacts, 'ana', 'otro'), isEmpty);
  });
}
