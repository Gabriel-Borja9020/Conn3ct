import 'dart:async';
import 'dart:io';

import 'package:pocketbase/pocketbase.dart';

import '../errors/app_error.dart';

/// Traduce errores técnicos del SDK de PocketBase a errores de dominio con
/// mensajes seguros para la interfaz (ARCHITECTURE.md §10, SECURITY.md §11).
///
/// [isLogin] ajusta el tratamiento de 400/401 durante el inicio de sesión para
/// no revelar si el correo existe.
AppError mapPocketBaseError(Object error, {bool isLogin = false}) {
  if (error is AppError) {
    return error;
  }

  if (error is TimeoutException) {
    return TimeoutError(cause: error);
  }

  if (error is SocketException) {
    return OfflineError(cause: error);
  }

  if (error is ClientException) {
    return _mapClientException(error, isLogin: isLogin);
  }

  return UnexpectedError(cause: error);
}

AppError _mapClientException(ClientException error, {required bool isLogin}) {
  final statusCode = error.statusCode;

  if (statusCode == 0) {
    final original = error.originalError;
    if (original is TimeoutException) {
      return TimeoutError(cause: error);
    }
    return OfflineError(cause: error);
  }

  final serverMessage = _safeServerMessage(error.response);

  switch (statusCode) {
    case 400:
      if (isLogin) {
        return InvalidCredentialsError(cause: error);
      }
      return ValidationError(cause: error, message: serverMessage);
    case 401:
      if (isLogin) {
        return InvalidCredentialsError(cause: error);
      }
      return SessionExpiredError(cause: error);
    case 403:
      return ForbiddenError(cause: error);
    case 404:
      return NotFoundError(cause: error);
    case 429:
      return RateLimitedError(cause: error, message: serverMessage);
    default:
      return UnexpectedError(cause: error);
  }
}

String? _safeServerMessage(Map<String, dynamic> response) {
  final message = response['message'];
  if (message is! String) {
    return null;
  }
  final trimmed = message.trim();
  if (trimmed.isEmpty ||
      trimmed == 'Something went wrong while processing your request.' ||
      trimmed == 'Failed to authenticate.') {
    return null;
  }
  return trimmed;
}
