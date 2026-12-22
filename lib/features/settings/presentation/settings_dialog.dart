import 'package:material_ui/material_ui.dart';

import '../../invitations/presentation/invitation_section.dart';
import '../../profile/presentation/profile_section.dart';

/// Diálogo de configuración: perfil propio e invitaciones.
class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.settings_outlined),
          SizedBox(width: 12),
          Expanded(child: Text('Configuración')),
        ],
      ),
      content: const SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileSection(),
              SizedBox(height: 18),
              Divider(),
              SizedBox(height: 18),
              InvitationSection(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
