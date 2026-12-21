import 'dart:io';

import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/config/pocketbase_config.dart';

Future<void> main() async {
  final client = PocketBase(pocketBaseUrl);
  try {
    final health = await client.health.check().timeout(
      const Duration(seconds: 5),
    );
    stdout.writeln('PocketBase responde en $pocketBaseUrl: ${health.message}');
  } catch (_) {
    stderr.writeln('No se pudo consultar PocketBase en $pocketBaseUrl.');
    exitCode = 1;
  }
}
