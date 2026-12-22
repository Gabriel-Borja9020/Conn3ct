import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/domain/avatar_image.dart';

/// Abre el selector de imágenes del sistema. Devuelve `null` si se cancela.
final avatarPickerProvider = Provider<Future<AvatarImage?> Function()>((ref) {
  return () async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      // Android reduce la imagen; Windows la entrega sin cambios.
      maxWidth: 1024,
      maxHeight: 1024,
    );
    return file == null ? null : AvatarImage(await file.readAsBytes());
  };
});
