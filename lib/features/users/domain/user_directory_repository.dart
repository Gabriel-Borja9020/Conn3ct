import 'public_user.dart';

/// Página de resultados de búsqueda de usuarios.
///
/// El servidor limita cada página a cinco registros y no devuelve el total.
class UserSearchResultPage {
  const UserSearchResultPage({
    required this.items,
    required this.page,
    required this.perPage,
    required this.hasMore,
  });

  final List<PublicUser> items;
  final int page;
  final int perPage;
  final bool hasMore;
}

/// Contrato de descubrimiento de usuarios y perfiles públicos.
abstract interface class UserDirectoryRepository {
  /// Busca usuarios visibles por identificador público.
  Future<UserSearchResultPage> search({
    required String publicIdQuery,
    required int page,
  });

  /// Obtiene el perfil público de [publicId].
  Future<PublicUser> fetchPublicProfile(String publicId);
}
