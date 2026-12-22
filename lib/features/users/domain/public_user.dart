/// Perfil público de otro usuario.
///
/// Solo contiene campos públicos definidos por la proyección del servidor;
/// nunca incluye correo, credenciales ni campos administrativos
/// (PROJECT_SPEC.md §3.3, API_RULES.md).
class PublicUser {
  const PublicUser({
    required this.id,
    required this.publicId,
    required this.displayName,
    required this.bio,
    this.avatarUrl = '',
  });

  final String id;
  final String publicId;
  final String displayName;
  final String bio;
  final String avatarUrl;

  @override
  bool operator ==(Object other) {
    return other is PublicUser &&
        other.id == id &&
        other.publicId == publicId &&
        other.displayName == displayName &&
        other.bio == bio &&
        other.avatarUrl == avatarUrl;
  }

  @override
  int get hashCode => Object.hash(id, publicId, displayName, bio, avatarUrl);
}
