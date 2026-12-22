import 'auth_user.dart';
import 'avatar_image.dart';

/// Contrato de autenticación y gestión de sesión.
abstract interface class AuthRepository {
  /// Restaura la sesión persistida.
  ///
  /// Devuelve `null` si no hay sesión. Lanza `SessionExpiredError` si la
  /// sesión guardada ya no es válida.
  Future<AuthUser?> restoreSession();

  /// Inicia sesión con correo electrónico y contraseña.
  Future<AuthUser> login({required String email, required String password});

  /// Registra una cuenta nueva y devuelve la sesión iniciada.
  ///
  /// Sin [invitationCode] el registro es abierto. Con un código de 9 dígitos,
  /// el servidor valida y consume la invitación y vincula la cuenta con quien
  /// invitó mediante un contacto y una conversación directa.
  Future<AuthUser> register({
    required String email,
    required String password,
    required String displayName,
    required String publicId,
    String? invitationCode,
  });

  /// Actualiza el nombre visible y la biografía del perfil propio.
  ///
  /// El identificador público, el correo y los campos administrativos no se
  /// modifican desde el cliente.
  Future<AuthUser> updateProfile({
    required String displayName,
    required String bio,
  });

  /// Sustituye la foto del perfil propio.
  Future<AuthUser> updateAvatar(AvatarImage image);

  /// Cierra la sesión y limpia la persistencia local.
  Future<void> logout();
}
