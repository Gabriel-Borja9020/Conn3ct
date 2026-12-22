import 'package:material_ui/material_ui.dart';

/// Aviso de carga fallida con opción de reintento.
class LoadRetry extends StatelessWidget {
  const LoadRetry({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('No se pudieron cargar los datos.'),
      TextButton(onPressed: onRetry, child: const Text('Reintentar')),
    ],
  );
}
