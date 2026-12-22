import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/network/server_address.dart';
import '../../auth/presentation/auth_controller.dart';

/// Cambia la dirección del servidor al que se conecta este dispositivo.
class ServerDialog extends ConsumerStatefulWidget {
  const ServerDialog({super.key});

  @override
  ConsumerState<ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends ConsumerState<ServerDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(serverAddressProvider),
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final previous = ref.read(serverAddressProvider);
      await ref.read(serverAddressProvider.notifier).change(_controller.text);
      if (!mounted) {
        return;
      }
      if (ref.read(serverAddressProvider) != previous &&
          ref.read(authControllerProvider) is AuthAuthenticated) {
        // Una sesión solo es válida en el servidor que la emitió.
        await ref.read(authControllerProvider.notifier).logout();
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error is ValidationError
              ? error.userMessage
              : 'No responde ningún servidor en esa dirección. Comprueba que '
                    'la laptop esté encendida y en la misma red Wi-Fi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Servidor'),
      content: SizedBox(
        width: 380,
        child: TextField(
          key: const ValueKey('server-address-field'),
          controller: _controller,
          enabled: !_saving,
          autocorrect: false,
          keyboardType: TextInputType.url,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: 'Dirección de la laptop',
            hintText: '192.168.1.10',
            errorText: _error,
            errorMaxLines: 4,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('save-server-button'),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Comprobando…' : 'Guardar'),
        ),
      ],
    );
  }
}
