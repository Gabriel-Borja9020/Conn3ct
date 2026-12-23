import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/presentation/auth_controller.dart';
import '../../server/presentation/server_dialog.dart';

class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 820;
            final content = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/branding/seraph_conn3ct.png',
                  key: const ValueKey('welcome-logo'),
                  semanticLabel: 'Seraph Conn3ct',
                  width: 260,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 32),
                Text(
                  'Tus conversaciones, en un mismo lugar.',
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Mensajería para Android y Windows',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 28),
                if (user != null) ...[
                  Text(
                    'Sesión iniciada como ${user.displayName}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text('@${user.publicId} · ${user.email}'),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.read(authControllerProvider.notifier).logout(),
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                  ),
                ] else ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton(
                        onPressed: () => context.go('/iniciar-sesion'),
                        child: const Text('Iniciar sesión'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/registro'),
                        child: const Text('Soy nuevo en la plataforma'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => context.go('/conversaciones'),
                  child: const Text('Abrir conversaciones'),
                ),
                TextButton.icon(
                  key: const ValueKey('server-button'),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const ServerDialog(),
                  ),
                  icon: const Icon(Icons.dns_outlined, size: 18),
                  label: const Text('Servidor'),
                ),
              ],
            );
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 48 : 24,
                vertical: 32,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 64).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: wide
                        ? Row(
                            children: [
                              Expanded(child: content),
                              const SizedBox(width: 48),
                              const Expanded(child: _SignalArtwork()),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              content,
                              const SizedBox(height: 24),
                              const SizedBox(
                                height: 150,
                                child: _SignalArtwork(),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SignalArtwork extends StatefulWidget {
  const _SignalArtwork();

  @override
  State<_SignalArtwork> createState() => _SignalArtworkState();
}

class _SignalArtworkState extends State<_SignalArtwork> {
  static const _images = [
    'assets/branding/presentacion1.jpeg',
    'assets/branding/presentacion2.jpeg',
  ];

  int _index = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        setState(() => _index = (_index + 1) % _images.length);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.05,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.asset(
            _images[_index],
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      ),
    );
  }
}
