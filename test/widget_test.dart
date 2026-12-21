import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/app/app.dart';

void main() {
  testWidgets('La ruta inicial muestra la bienvenida', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('welcome-logo')), findsOneWidget);
    expect(find.text('Mensajería para Android y Windows'), findsOneWidget);
  });

  testWidgets('El formulario abre sin invitación y permite volver', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soy nuevo en la plataforma'));
    await tester.pumpAndSettle();
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Confirmar contraseña'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Soy nuevo en la plataforma'), findsOneWidget);
  });

  testWidgets('La vista previa muestra un aviso al pulsar Crear cuenta', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SeraphApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soy nuevo en la plataforma'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'persona@example.com');
    await tester.enterText(fields.at(1), 'ejemplo');
    await tester.enterText(fields.at(2), 'ejemplo');
    final submit = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      find.text('Vista previa. La creación de cuentas aún no está conectada.'),
      findsOneWidget,
    );
  });
}
