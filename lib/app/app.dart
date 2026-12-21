import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/login_page.dart';
import '../features/welcome/presentation/welcome_page.dart';
import '../features/registration/presentation/registration_page.dart';
import '../features/chat_demo/presentation/chat_demo_page.dart';
import '../features/conversations/presentation/conversations_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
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
  ref.onDispose(router.dispose);
  return router;
});

class SeraphApp extends ConsumerWidget {
  const SeraphApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Seraph Conn3ct',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff2563eb)),
        scaffoldBackgroundColor: const Color(0xfff4f7fc),
        useMaterial3: true,
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
