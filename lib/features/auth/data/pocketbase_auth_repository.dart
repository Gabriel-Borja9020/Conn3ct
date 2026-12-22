import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/network/avatar_url.dart';
import '../../../core/network/pocketbase_error_mapper.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import '../domain/avatar_image.dart';

/// Implementación de [AuthRepository] sobre la API de PocketBase.
///
/// - Inicio de sesión: endpoint nativo `auth-with-password` de `users`.
/// - Registro: endpoint de servidor `/api/seraph/register` (abierto, sin
///   invitación, con validación y creación atómica en servidor).
/// - Restauración: renueva el token con `auth-refresh` si la sesión local
///   sigue vigente.
/// - Cierre de sesión: limpia el `AuthStore` y su persistencia segura.
class PocketBaseAuthRepository implements AuthRepository {
  PocketBaseAuthRepository(this._client);

  final PocketBase _client;

  @override
  Future<AuthUser?> restoreSession() async {
    final token = _client.authStore.token;
    if (token.isEmpty) {
      return null;
    }

    bool isValid;
    try {
      isValid = _client.authStore.isValid;
    } catch (_) {
      isValid = false;
    }

    if (!isValid) {
      _client.authStore.clear();
      throw const SessionExpiredError();
    }

    try {
      final auth = await _client.collection('users').authRefresh();
      return _mapRecord(auth.record);
    } on ClientException catch (error) {
      if (error.statusCode == 401) {
        _client.authStore.clear();
        throw SessionExpiredError(cause: error);
      }
      if (error.statusCode == 0) {
        final record = _client.authStore.record;
        if (record != null && record.id.isNotEmpty) {
          return _mapRecord(record);
        }
      }
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final auth = await _client
          .collection('users')
          .authWithPassword(email.trim(), password);
      return _mapRecord(auth.record);
    } catch (error) {
      throw mapPocketBaseError(error, isLogin: true);
    }
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
    required String displayName,
    required String publicId,
    String? invitationCode,
  }) async {
    try {
      final normalizedCode = invitationCode?.replaceAll(RegExp(r'\s+'), '');
      final response = await _client.send<Map<String, dynamic>>(
        '/api/seraph/register',
        method: 'POST',
        body: {
          'email': email.trim(),
          'password': password,
          'display_name': displayName.trim(),
          'public_id': publicId.trim().toLowerCase(),
          if (normalizedCode != null && normalizedCode.isNotEmpty)
            'invitation_code': normalizedCode,
        },
      );

      final auth = RecordAuth.fromJson(response);
      if (auth.token.isEmpty || auth.record.id.isEmpty) {
        throw const UnexpectedError();
      }

      // El endpoint personalizado no pasa por RecordService, por lo que el
      // SDK no actualiza el AuthStore automáticamente.
      _client.authStore.save(auth.token, auth.record);
      return _mapRecord(auth.record);
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<AuthUser> updateProfile({
    required String displayName,
    required String bio,
  }) => _updateOwnRecord(
    body: {'display_name': displayName.trim(), 'bio': bio.trim()},
  );

  @override
  Future<AuthUser> updateAvatar(AvatarImage image) => _updateOwnRecord(
    files: [
      http.MultipartFile.fromBytes(
        'avatar',
        image.bytes,
        filename: 'avatar.${image.extension}',
      ),
    ],
  );

  Future<AuthUser> _updateOwnRecord({
    Map<String, dynamic> body = const {},
    List<http.MultipartFile> files = const [],
  }) async {
    final recordId = _client.authStore.record?.id ?? '';
    if (recordId.isEmpty) {
      throw const SessionExpiredError();
    }
    try {
      final record = await _client
          .collection('users')
          .update(recordId, body: body, files: files);
      // Mantiene sincronizada la sesión persistida con el perfil actualizado.
      _client.authStore.save(_client.authStore.token, record);
      return _mapRecord(record);
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  }

  @override
  Future<void> logout() async {
    _client.authStore.clear();
  }

  AuthUser _mapRecord(RecordModel record) {
    return AuthUser(
      id: record.id,
      email: record.get<String>('email', ''),
      publicId: record.get<String>('public_id', ''),
      displayName: record.get<String>('display_name', ''),
      bio: record.get<String>('bio', ''),
      discoverable: record.get<bool>('discoverable', true),
      avatarUrl: avatarUrl(
        _client,
        record.id,
        record.get<String>('avatar', ''),
      ),
    );
  }
}
