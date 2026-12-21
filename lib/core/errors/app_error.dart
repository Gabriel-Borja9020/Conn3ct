/// Errores de dominio comprensibles para la capa de presentación.
///
/// Ningún mensaje expuesto al usuario incluye stack traces, tokens ni detalles
/// internos (ARCHITECTURE.md §10, SECURITY.md §11).
sealed class AppError implements Exception {
  const AppError({this.cause});

  /// Causa técnica original, destinada solo a registro interno.
  final Object? cause;

  /// Código estable para pruebas, registro y traducción.
  String get code;

  /// Mensaje seguro para mostrar en la interfaz.
  String get userMessage;

  @override
  String toString() => '$runtimeType($code)';
}

/// La sesión existente expiró o dejó de ser válida.
final class SessionExpiredError extends AppError {
  const SessionExpiredError({super.cause});

  @override
  String get code => 'session_expired';

  @override
  String get userMessage => 'Tu sesión expiró. Inicia sesión nuevamente.';
}

/// El usuario autenticado no tiene permiso para la operación.
final class ForbiddenError extends AppError {
  const ForbiddenError({super.cause});

  @override
  String get code => 'forbidden';

  @override
  String get userMessage => 'No tienes permiso para realizar esta acción.';
}

/// El recurso solicitado no existe o no está disponible.
final class NotFoundError extends AppError {
  const NotFoundError({super.cause});

  @override
  String get code => 'not_found';

  @override
  String get userMessage => 'El recurso solicitado no está disponible.';
}

/// No hay conectividad con el servidor.
final class OfflineError extends AppError {
  const OfflineError({super.cause});

  @override
  String get code => 'offline';

  @override
  String get userMessage =>
      'Sin conexión. Revisa tu red e inténtalo nuevamente.';
}

/// La operación excedió el tiempo de espera.
final class TimeoutError extends AppError {
  const TimeoutError({super.cause});

  @override
  String get code => 'timeout';

  @override
  String get userMessage =>
      'La operación tardó demasiado. Inténtalo nuevamente.';
}

/// Los datos proporcionados no cumplen las reglas de validación.
final class ValidationError extends AppError {
  const ValidationError({super.cause, this.message});

  /// Mensaje seguro opcional proporcionado por la capa de datos.
  final String? message;

  @override
  String get code => 'validation';

  @override
  String get userMessage =>
      message ?? 'Los datos proporcionados no son válidos.';
}

/// La aplicación no tiene una configuración de backend válida.
final class ConfigurationError extends AppError {
  const ConfigurationError({super.cause});

  @override
  String get code => 'configuration';

  @override
  String get userMessage =>
      'La aplicación no está configurada para conectarse al servidor.';
}

/// Las credenciales de inicio de sesión no son válidas.
final class InvalidCredentialsError extends AppError {
  const InvalidCredentialsError({super.cause});

  @override
  String get code => 'invalid_credentials';

  @override
  String get userMessage => 'Correo electrónico o contraseña incorrectos.';
}

/// Se superó el límite de intentos permitido por el servidor.
final class RateLimitedError extends AppError {
  const RateLimitedError({super.cause, this.message});

  /// Mensaje seguro opcional proporcionado por el servidor.
  final String? message;

  @override
  String get code => 'rate_limited';

  @override
  String get userMessage =>
      message ??
      'Demasiados intentos. Espera unos minutos antes de intentarlo de nuevo.';
}

/// Error no previsto o no clasificado.
final class UnexpectedError extends AppError {
  const UnexpectedError({super.cause});

  @override
  String get code => 'unexpected';

  @override
  String get userMessage =>
      'Ocurrió un error inesperado. Inténtalo nuevamente.';
}
