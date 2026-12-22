import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seraph_conn3ct/features/conversations/presentation/widgets/emoji_panel.dart';
import 'package:unicode_emojis/unicode_emojis.dart';

void main() {
  test(
    'El catálogo compatible es amplio y excluye emojis demasiado nuevos',
    () {
      expect(compatibleEmojis.length, greaterThan(1500));
      expect(
        compatibleEmojis.every((emoji) => double.parse(emoji.addedIn) <= 12.0),
        isTrue,
      );
      expect(compatibleEmojis.any((emoji) => emoji.emoji == '👍'), isTrue);
      // 🫠 (melting face) se añadió en Emoji 14 y no está en Windows 10.
      expect(compatibleEmojis.any((emoji) => emoji.emoji == '🫠'), isFalse);
      expect(
        UnicodeEmojis.allEmojis.length,
        greaterThan(compatibleEmojis.length),
      );
    },
  );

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
