import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/network/avatar_url.dart';
import '../../../core/network/pocketbase_error_mapper.dart';
import '../domain/public_user.dart';
import '../domain/user_directory_repository.dart';

/// Implementación de [UserDirectoryRepository] sobre las rutas de servidor de
/// descubrimiento (`/api/seraph/users/...`).
///
/// El servidor autentica la petición, filtra por `discoverable = true`, limita
/// la página a cinco resultados y proyecta solo campos públicos.
class PocketBaseUserDirectoryRepository implements UserDirectoryRepository {
  PocketBaseUserDirectoryRepository(this._client);

  final PocketBase _client;

  @override
  Future<UserSearchResultPage> search({
    required String publicIdQuery,
    required int page,
  }) async {
    try {
      final response = await _client.send<Map<String, dynamic>>(
        '/api/seraph/users/search',
        method: 'GET',
        query: {'q': publicIdQuery, 'page': '$page'},
      );

      final rawItems = response['items'];
      final items = rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(_mapPublicUser)
                .toList(growable: false)
          : const <PublicUser>[];

      final rawPage = response['page'];
      final rawPerPage = response['per_page'];

      return UserSearchResultPage(
        items: items,
        page: rawPage is num ? rawPage.toInt() : page,
        perPage: rawPerPage is num ? rawPerPage.toInt() : 5,
        hasMore: response['has_more'] == true,
      );
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<PublicUser> fetchPublicProfile(String publicId) async {
    try {
      final response = await _client.send<Map<String, dynamic>>(
        '/api/seraph/users/${Uri.encodeComponent(publicId)}',
        method: 'GET',
      );
      return _mapPublicUser(response);
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  PublicUser _mapPublicUser(Map<String, dynamic> json) {
    final id = _string(json['id']);
    final publicId = _string(json['public_id']);
    if (id.isEmpty || publicId.isEmpty) {
      throw const UnexpectedError();
    }

    return PublicUser(
      id: id,
      publicId: publicId,
      displayName: _string(json['display_name']),
      bio: _string(json['bio']),
      avatarUrl: avatarUrl(_client, id, _string(json['avatar'])),
    );
  }

  String _string(Object? value) => value is String ? value : '';
}
