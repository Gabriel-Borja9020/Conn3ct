import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design/seraph_design.dart';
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

class _SignalArtwork extends StatelessWidget {
  const _SignalArtwork();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.05,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: const ColoredBox(
            color: SeraphDesign.ink,
            child: CustomPaint(painter: _SignalPainter()),
          ),
        ),
      ),
    );
  }
}

class _SignalPainter extends CustomPainter {
  const _SignalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 400, size.height / 380);
    final grid = Paint()..color = const Color(0xff24465b);
    for (var x = 16.0; x < 400; x += 16) {
      for (var y = 16.0; y < 380; y += 16) {
        canvas.drawCircle(Offset(x, y), 1, grid);
      }
    }
    // Offset contours trace two overlapping speech shapes.
    void contours(Offset origin, Color color, bool mirrored) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      if (mirrored) canvas.scale(-1, 1);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeJoin = StrokeJoin.round;
      for (var i = 0; i < 7; i++) {
        final d = i * 7.0;
        final path = Path()
          ..moveTo(30 + d, 0 + d)
          ..lineTo(144 - d, 0 + d)
          ..quadraticBezierTo(174 - d, d, 174 - d, 30 + d)
          ..lineTo(174 - d, 76 - d)
          ..quadraticBezierTo(174 - d, 106 - d, 144 - d, 106 - d)
          ..lineTo(67, 106 - d)
          ..lineTo(26 + d, 132 - d)
          ..lineTo(26 + d, 104 - d)
          ..quadraticBezierTo(d, 100 - d, d, 76 - d)
          ..lineTo(d, 30 + d)
          ..quadraticBezierTo(d, d, 30 + d, d)
          ..close();
        paint.color = color.withValues(alpha: 1 - i * 0.075);
        canvas.drawPath(path, paint);
      }
      canvas.restore();
    }

    contours(const Offset(43, 78), SeraphDesign.aqua, false);
    contours(const Offset(358, 181), const Color(0xff62a9d2), true);
    final dot = Paint()..color = SeraphDesign.aqua;
    canvas.drawCircle(const Offset(57, 312), 4, dot);
    canvas.drawCircle(const Offset(344, 59), 4, dot);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SignalPainter oldDelegate) => false;
}
