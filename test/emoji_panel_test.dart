import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/features/chat_demo/presentation/emoji_panel.dart';

void main() {
  testWidgets('Permite elegir variantes de tono de piel', (tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 450,
            child: EmojiPanel(
              recent: const [],
              onSelected: (emoji) => selected = emoji.emoji,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Personas'));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('👋').first);
    await tester.pumpAndSettle();
    expect(find.text('Variantes de emoji'), findsOneWidget);
    await tester.tap(find.text('👋🏽'));
    await tester.pumpAndSettle();
    expect(selected, '👋🏽');
  });
}
