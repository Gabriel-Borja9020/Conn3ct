import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../data/auth_repository_provider.dart';
import '../domain/auth_user.dart';
import '../domain/avatar_image.dart';

/// Estado de sesión de la aplicación.
sealed class AuthSessionState {
  const AuthSessionState();
}

/// Se está restaurando la sesión persistida.
final class AuthRestoring extends AuthSessionState {
  const AuthRestoring();
}

/// No hay una sesión activa.
final class AuthUnauthenticated extends AuthSessionState {
  const AuthUnauthenticated({this.notice});

  /// Aviso seguro para mostrar en la pantalla de inicio de sesión.
  final String? notice;
}

/// Hay una sesión activa.
final class AuthAuthenticated extends AuthSessionState {
  const AuthAuthenticated(this.user);

  final AuthUser user;
}

/// Controlador de sesión: restaura, inicia, registra y cierra sesión.
final authControllerProvider =
    NotifierProvider<AuthController, AuthSessionState>(AuthController.new);

class AuthController extends Notifier<AuthSessionState> {
  @override
  AuthSessionState build() {
    unawaited(Future<void>.microtask(restore));
    return const AuthRestoring();
  }

  /// Restaura la sesión persistida y la valida contra el servidor.
  Future<void> restore() async {
    final repository = ref.read(authRepositoryProvider);
    try {
      final user = await repository.restoreSession();
      if (!ref.mounted) {
        return;
      }
      state = user == null
          ? const AuthUnauthenticated()
          : AuthAuthenticated(user);
    } on AppError catch (error) {
      if (!ref.mounted) {
        return;
      }
      state = AuthUnauthenticated(notice: error.userMessage);
    } catch (_) {
      if (!ref.mounted) {
        return;
      }
      state = AuthUnauthenticated(notice: const UnexpectedError().userMessage);
    }
  }

  Future<void> login({required String email, required String password}) async {
    final user = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    if (!ref.mounted) {
      return;
    }
    state = AuthAuthenticated(user);
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required String publicId,
    String? invitationCode,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .register(
          email: email,
          password: password,
          displayName: displayName,
          publicId: publicId,
          invitationCode: invitationCode,
        );
    if (!ref.mounted) {
      return;
    }
    state = AuthAuthenticated(user);
  }

  Future<AuthUser> updateProfile({
    required String displayName,
    required String bio,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .updateProfile(displayName: displayName, bio: bio);
    if (!ref.mounted) {
      return user;
    }
    state = AuthAuthenticated(user);
    return user;
  }

  /// Sustituye la foto del perfil propio.
  Future<void> updateAvatar(AvatarImage image) async {
    final user = await ref.read(authRepositoryProvider).updateAvatar(image);
    if (ref.mounted) {
      state = AuthAuthenticated(user);
    }
  }

  /// Cierra la sesión local cuando el servidor deja de aceptarla.
  void expireSession() {
    unawaited(ref.read(authRepositoryProvider).logout());
    state = AuthUnauthenticated(
      notice: const SessionExpiredError().userMessage,
    );
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    if (!ref.mounted) {
      return;
    }
    state = const AuthUnauthenticated(notice: 'Sesión cerrada.');
  }
}
