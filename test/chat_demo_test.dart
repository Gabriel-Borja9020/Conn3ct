import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/app/app.dart';

void main() {
  testWidgets('Chat estrecho permite abrir, escribir y volver', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar chat de muestra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mensaje de prueba');
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();
    expect(find.text('Mensaje de prueba'), findsOneWidget);
    await tester.tap(find.byTooltip('Conversaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Luis'), findsOneWidget);
  });

  testWidgets('Chat ancho muestra lista y conversación juntas', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar chat de muestra'));
    await tester.pumpAndSettle();
    expect(find.text('Conversaciones'), findsOneWidget);
    expect(find.text('Luis'), findsOneWidget);
    await tester.tap(find.text('Luis'));
    await tester.pumpAndSettle();
    expect(find.text('Conversación de ejemplo'), findsOneWidget);
  });

  testWidgets('Busca conversaciones y conserva borradores al cambiar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar chat de muestra'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Luis');
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsNothing);
    await tester.enterText(find.byType(TextFormField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Borrador');
    await tester.tap(find.byTooltip('Añadir emoji'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'pulgar');
    await tester.pumpAndSettle();
    await tester.tap(find.text('👍'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conversaciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luis'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conversaciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.text('Borrador👍'), findsOneWidget);
  });
}
