import 'auth_user.dart';

/// Contrato de autenticación y gestión de sesión.
abstract interface class AuthRepository {
  /// Restaura la sesión persistida.
  ///
  /// Devuelve `null` si no hay sesión. Lanza `SessionExpiredError` si la
  /// sesión guardada ya no es válida.
  Future<AuthUser?> restoreSession();

  /// Inicia sesión con correo electrónico y contraseña.
  Future<AuthUser> login({required String email, required String password});

  /// Registra una cuenta nueva sin invitación y devuelve la sesión iniciada.
  Future<AuthUser> register({
    required String email,
    required String password,
    required String displayName,
    required String publicId,
  });

  /// Cierra la sesión y limpia la persistencia local.
  Future<void> logout();
}
