import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AspectRatio(
                    aspectRatio: 1238 / 402,
                    child: Image.asset(
                      'assets/branding/seraph_conn3ct.png',
                      key: const ValueKey('welcome-logo'),
                      semanticLabel: 'Seraph Conn3ct',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Mensajería para Android y Windows',
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: () => context.go('/registro'),
                    child: const Text('Soy nuevo en la plataforma'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => context.go('/conversaciones'),
                    child: const Text('Abrir conversaciones'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => context.go('/chat-demo'),
                    child: const Text('Explorar chat de muestra'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
