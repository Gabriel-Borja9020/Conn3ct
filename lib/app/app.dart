import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../design/seraph_design.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/presence/presentation/connection_controller.dart';
import '../features/welcome/presentation/welcome_page.dart';
import '../features/registration/presentation/registration_page.dart';
import '../features/chat_demo/presentation/chat_demo_page.dart';
import '../features/conversations/presentation/conversations_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier<bool>(false);
  ref.listen(
    authControllerProvider.select((auth) => auth is AuthUnauthenticated),
    (_, unauthenticated) => sessionChanges.value = unauthenticated,
    fireImmediately: true,
  );
  final router = GoRouter(
    refreshListenable: sessionChanges,
    redirect: (context, state) =>
        sessionChanges.value && state.matchedLocation == '/conversaciones'
        ? '/iniciar-sesion'
        : null,
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomePage()),
      GoRoute(
        path: '/iniciar-sesion',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/registro',
        builder: (context, state) => const RegistrationPage(),
      ),
      GoRoute(
        path: '/chat-demo',
        builder: (context, state) => const ChatDemoPage(),
      ),
      GoRoute(
        path: '/conversaciones',
        builder: (context, state) => const ConversationsPage(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanges.dispose();
  });
  return router;
});

class SeraphApp extends ConsumerStatefulWidget {
  const SeraphApp({super.key});

  @override
  ConsumerState<SeraphApp> createState() => _SeraphAppState();
}

class _SeraphAppState extends ConsumerState<SeraphApp> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    // Mantiene el latido de presencia mientras la aplicación está abierta.
    ref.listenManual(connectionControllerProvider, (_, _) {});
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  void _registerInteraction() =>
      ref.read(connectionControllerProvider.notifier).registerInteraction();

  bool _onKey(KeyEvent event) {
    _registerInteraction();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _registerInteraction(),
      onPointerSignal: (_) => _registerInteraction(),
      child: MaterialApp.router(
        title: 'Seraph Conn3ct',
        debugShowCheckedModeBanner: false,
        theme: SeraphDesign.theme(),
        routerConfig: ref.watch(routerProvider),
      ),
    );
  }
}
