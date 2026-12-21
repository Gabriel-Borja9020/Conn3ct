import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app/app.dart';
import 'core/network/pocketbase_provider.dart';
import 'core/storage/session_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sessionStore = SecureSessionStore(const FlutterSecureStorage());
  String? initialSession;
  try {
    initialSession = await sessionStore.read();
  } catch (_) {
    // Si el almacenamiento seguro no está disponible, se inicia sin sesión.
    initialSession = null;
  }

  runApp(
    ProviderScope(
      overrides: [
        sessionStoreProvider.overrideWithValue(sessionStore),
        initialSessionProvider.overrideWithValue(initialSession),
      ],
      child: const SeraphApp(),
    ),
  );
}
