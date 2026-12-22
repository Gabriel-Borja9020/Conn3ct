import 'dart:typed_data';

import '../../../core/errors/app_error.dart';

/// Imagen validada para usarla como foto de perfil.
class AvatarImage {
  const AvatarImage._(this.bytes, this.extension);

  /// Comprueba tamaño y formato a partir del contenido, no del nombre. Aplica
  /// los mismos límites que el campo `users.avatar` del servidor.
  factory AvatarImage(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw const ValidationError(message: 'La imagen no puede superar 5 MB.');
    }
    final extension = _extensionOf(bytes);
    if (extension == null) {
      throw const ValidationError(
        message: 'Elige una imagen JPG, PNG o GIF válida.',
      );
    }
    return AvatarImage._(bytes, extension);
  }

  static const maxBytes = 5 * 1024 * 1024;

  final Uint8List bytes;
  final String extension;

  static String? _extensionOf(Uint8List bytes) {
    bool startsWith(List<int> signature) {
      if (bytes.length < signature.length) {
        return false;
      }
      for (var i = 0; i < signature.length; i++) {
        if (bytes[i] != signature[i]) {
          return false;
        }
      }
      return true;
    }

    if (startsWith(const [0xff, 0xd8, 0xff])) {
      return 'jpg';
    }
    if (startsWith(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) {
      return 'png';
    }
    return startsWith(const [0x47, 0x49, 0x46, 0x38]) ? 'gif' : null;
  }
}
