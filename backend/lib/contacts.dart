/// Una amistad aceptada entre dos personas.
class Contact {
  const Contact(this.userA, this.userB);

  final String userA;
  final String userB;

  String? otherThan(String userId) {
    if (userA == userId) return userB;
    if (userB == userId) return userA;
    return null;
  }
}

/// Calcula contactos compartidos a partir de una lista de amistades disponible.
List<String> mutualContacts(
  Iterable<Contact> contacts,
  String first,
  String second,
) {
  final firstContacts = <String>{};
  final secondContacts = <String>{};
  for (final contact in contacts) {
    final firstOther = contact.otherThan(first);
    final secondOther = contact.otherThan(second);
    if (firstOther != null) firstContacts.add(firstOther);
    if (secondOther != null) secondContacts.add(secondOther);
  }
  return firstContacts.intersection(secondContacts).toList()..sort();
}
