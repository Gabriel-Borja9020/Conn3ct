import 'package:pocketbase/pocketbase.dart';

/// Dirección de la miniatura de la foto de perfil, o cadena vacía si no hay.
///
/// `200x200` es la miniatura declarada en el campo `users.avatar`.
String avatarUrl(PocketBase client, String userId, String fileName) {
  if (userId.isEmpty || fileName.isEmpty) {
    return '';
  }
  return client.buildURL(
    '/api/files/users/${Uri.encodeComponent(userId)}/'
    '${Uri.encodeComponent(fileName)}',
    {'thumb': '200x200'},
  ).toString();
}
