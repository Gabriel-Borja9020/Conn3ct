import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketbase/pocketbase.dart';

import '../config/pocketbase_config.dart';

/// Dirección base configurable al compilar con --dart-define=POCKETBASE_URL=... .
final pocketBaseUrlProvider = Provider<String>((ref) {
  return pocketBaseUrl;
});

/// Cliente compartido por los futuros repositorios de datos.
final pocketBaseProvider = Provider<PocketBase>((ref) {
  return PocketBase(ref.watch(pocketBaseUrlProvider));
});
