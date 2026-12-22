import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../presence/presentation/connection_controller.dart';

/// Aviso visible mientras el servidor no responde.
class ConnectionBanner extends ConsumerWidget {
  const ConnectionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(
      connectionControllerProvider.select(
        (connection) => connection.link == ServerLink.offline,
      ),
    );
    if (!offline) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('connection-banner'),
        width: double.infinity,
        color: colors.errorContainer,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          'Sin conexión con el servidor. Reintentando…',
          style: TextStyle(color: colors.onErrorContainer),
        ),
      ),
    );
  }
}
