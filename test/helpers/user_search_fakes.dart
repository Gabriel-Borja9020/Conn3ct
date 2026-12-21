import 'package:seraph_conn3ct/features/users/domain/public_user.dart';
import 'package:seraph_conn3ct/features/users/domain/user_directory_repository.dart';

/// Repositorio de usuarios simulado con paginación y errores controlables.
class FakeUserDirectoryRepository implements UserDirectoryRepository {
  FakeUserDirectoryRepository([List<PublicUser>? users])
    : users = users ?? const <PublicUser>[];

  final List<PublicUser> users;
  final List<({String query, int page})> requests = [];

  Object? error;
  int? failOnPage;
  int perPage = 5;

  @override
  Future<UserSearchResultPage> search({
    required String publicIdQuery,
    required int page,
  }) async {
    requests.add((query: publicIdQuery, page: page));
    final failure = error;
    if (failure != null && (failOnPage == null || failOnPage == page)) {
      throw failure;
    }

    final matches = users
        .where((user) => user.publicId.contains(publicIdQuery))
        .toList(growable: false);
    final start = (page - 1) * perPage;
    final end = (start + perPage).clamp(0, matches.length);
    final items = start >= matches.length
        ? const <PublicUser>[]
        : matches.sublist(start, end);

    return UserSearchResultPage(
      items: items,
      page: page,
      perPage: perPage,
      hasMore: end < matches.length,
    );
  }

  @override
  Future<PublicUser> fetchPublicProfile(String publicId) async {
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return users.firstWhere((user) => user.publicId == publicId);
  }
}
