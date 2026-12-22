/// Usuario autenticado en la aplicación.
///
/// Solo contiene los datos del perfil propio necesarios para la sesión; nunca
/// credenciales, tokens ni campos administrativos.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.publicId,
    required this.displayName,
    required this.bio,
    required this.discoverable,
    this.avatarUrl = '',
  });

  final String id;
  final String email;
  final String publicId;
  final String displayName;
  final String bio;
  final bool discoverable;

  /// Dirección de la foto de perfil; vacía si no hay.
  final String avatarUrl;

  @override
  bool operator ==(Object other) {
    return other is AuthUser &&
        other.id == id &&
        other.email == email &&
        other.publicId == publicId &&
        other.displayName == displayName &&
        other.bio == bio &&
        other.discoverable == discoverable &&
        other.avatarUrl == avatarUrl;
  }

  @override
  int get hashCode => Object.hash(
    id,
    email,
    publicId,
    displayName,
    bio,
    discoverable,
    avatarUrl,
  );
}
