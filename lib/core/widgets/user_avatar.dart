import 'package:material_ui/material_ui.dart';

import '../../design/seraph_design.dart';

/// Foto de perfil con la inicial del nombre como respaldo.
///
/// La inicial se muestra si no hay foto, mientras carga y si la carga falla.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl = '',
    this.radius = 20,
  });

  final String name;
  final String imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = Text(
      trimmed.isEmpty
          ? '?'
          : String.fromCharCode(trimmed.runes.first).toUpperCase(),
      style: TextStyle(fontSize: radius * 0.85),
    );
    return CircleAvatar(
      radius: radius,
      backgroundColor: SeraphDesign.paper,
      foregroundColor: SeraphDesign.ocean,
      child: imageUrl.isEmpty
          ? initial
          : ClipOval(
              child: Image.network(
                imageUrl,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                frameBuilder: (_, child, frame, synchronous) =>
                    synchronous || frame != null
                    ? child
                    : Center(child: initial),
                errorBuilder: (_, _, _) => Center(child: initial),
              ),
            ),
    );
  }
}
