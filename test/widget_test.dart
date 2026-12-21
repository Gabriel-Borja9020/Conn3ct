import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seraph_conn3ct/app/app.dart';

void main() {
  testWidgets('La ruta inicial muestra la bienvenida', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    expect(find.text('Seraph Conn3ct'), findsOneWidget);
    expect(find.text('Mensajería para Android y Windows'), findsOneWidget);
  });
}
