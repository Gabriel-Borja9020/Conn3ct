import 'package:seraph_conn3ct/core/storage/session_store.dart';
import 'package:seraph_conn3ct/features/auth/domain/auth_repository.dart';
import 'package:seraph_conn3ct/features/auth/domain/auth_user.dart';
import 'package:seraph_conn3ct/features/auth/domain/avatar_image.dart';

/// Repositorio de autenticación simulado para pruebas de interfaz y flujo.
class FakeAuthRepository implements AuthRepository {
  AuthUser? restoredUser;
  AuthUser user = const AuthUser(
    id: 'user_a',
    email: 'a@example.com',
    publicId: 'usuario_a',
    displayName: 'Usuario A',
    bio: '',
    discoverable: true,
  );

  String? loginEmail;
  String? loginPassword;
  String? registerEmail;
  String? registerPassword;
  String? registerDisplayName;
  String? registerPublicId;
  String? registerInvitationCode;
  bool logoutCalled = false;

  Object? loginError;
  Object? registerError;
  Object? restoreError;
  Object? updateProfileError;
  String? updatedDisplayName;
  String? updatedBio;
  Object? updateAvatarError;
  AvatarImage? updatedAvatar;

  @override
  Future<AuthUser?> restoreSession() async {
    final error = restoreError;
    if (error != null) {
      throw error;
    }
    return restoredUser;
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    loginEmail = email;
    loginPassword = password;
    final error = loginError;
    if (error != null) {
      throw error;
    }
    return user;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
    required String displayName,
    required String publicId,
    String? invitationCode,
  }) async {
    registerEmail = email;
    registerPassword = password;
    registerDisplayName = displayName;
    registerPublicId = publicId;
    registerInvitationCode = invitationCode;
    final error = registerError;
    if (error != null) {
      throw error;
    }
    return AuthUser(
      id: user.id,
      email: email,
      publicId: publicId,
      displayName: displayName,
      bio: '',
      discoverable: true,
    );
  }

  @override
  Future<AuthUser> updateProfile({
    required String displayName,
    required String bio,
  }) async {
    updatedDisplayName = displayName;
    updatedBio = bio;
    final error = updateProfileError;
    if (error != null) {
      throw error;
    }
    user = AuthUser(
      id: user.id,
      email: user.email,
      publicId: user.publicId,
      displayName: displayName,
      bio: bio,
      discoverable: user.discoverable,
    );
    return user;
  }

  @override
  Future<AuthUser> updateAvatar(AvatarImage image) async {
    final error = updateAvatarError;
    if (error != null) {
      throw error;
    }
    updatedAvatar = image;
    user = AuthUser(
      id: user.id,
      email: user.email,
      publicId: user.publicId,
      displayName: user.displayName,
      bio: user.bio,
      discoverable: user.discoverable,
      avatarUrl: 'http://127.0.0.1:8090/avatar.${image.extension}',
    );
    return user;
  }

  @override
  Future<void> logout() async {
    logoutCalled = true;
    restoredUser = null;
  }
}

/// Almacén de sesión en memoria para pruebas de repositorio.
class InMemorySessionStore implements SessionStore {
  InMemorySessionStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String data) async {
    value = data;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}
