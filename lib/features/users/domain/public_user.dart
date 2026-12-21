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
  });

  final String id;
  final String publicId;
  final String displayName;
  final String bio;

  /// Inicial visible para avatares textuales.
  String get initial {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      return '?';
    }
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  bool operator ==(Object other) {
    return other is PublicUser &&
        other.id == id &&
        other.publicId == publicId &&
        other.displayName == displayName &&
        other.bio == bio;
  }

  @override
  int get hashCode => Object.hash(id, publicId, displayName, bio);
}
