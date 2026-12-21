import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:seraph_conn3ct/core/network/pocketbase_provider.dart';

void main() {
  test('El proveedor crea un cliente con la URL configurada', () {
    final container = ProviderContainer(
      overrides: [
        pocketBaseUrlProvider.overrideWithValue('http://127.0.0.1:8090'),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(pocketBaseProvider), isA<PocketBase>());
    expect(container.read(pocketBaseUrlProvider), 'http://127.0.0.1:8090');
  });
}
