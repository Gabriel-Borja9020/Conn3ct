import 'package:material_ui/material_ui.dart';
import 'package:unicode_emojis/unicode_emojis.dart';

const _labels = <Category, String>{
  Category.smileysAndEmotion: 'Caras y emociones',
  Category.peopleAndBody: 'Personas',
  Category.animalsAndNature: 'Animales y naturaleza',
  Category.foodAndDrink: 'Comida y bebida',
  Category.travelAndPlaces: 'Viajes y lugares',
  Category.activities: 'Actividades',
  Category.objects: 'Objetos',
  Category.symbols: 'Símbolos',
  Category.flags: 'Banderas',
};

const _icons = <Category, IconData>{
  Category.smileysAndEmotion: Icons.sentiment_satisfied_alt,
  Category.peopleAndBody: Icons.people_outline,
  Category.animalsAndNature: Icons.pets,
  Category.foodAndDrink: Icons.restaurant,
  Category.travelAndPlaces: Icons.flight,
  Category.activities: Icons.sports_soccer,
  Category.objects: Icons.lightbulb_outline,
  Category.symbols: Icons.favorite_border,
  Category.flags: Icons.flag_outlined,
};

// Términos frecuentes para buscar en español en el catálogo Unicode.
const _translations = <String, String>{
  'sonrisa': 'smile',
  'feliz': 'smile',
  'triste': 'sad',
  'corazon': 'heart',
  'amor': 'heart',
  'risa': 'laugh',
  'llorar': 'cry',
  'fuego': 'fire',
  'perro': 'dog',
  'gato': 'cat',
  'cafe': 'coffee',
  'pizza': 'pizza',
  'mano': 'hand',
  'pulgar': 'thumbs',
  'fiesta': 'party',
  'beso': 'kiss',
  'sol': 'sun',
  'luna': 'moon',
  'avion': 'airplane',
};

String _normalize(String text) => text.toLowerCase().replaceAllMapped(
  RegExp('[áéíóúüñ]'),
  (match) => const {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  }[match[0]]!,
);

class EmojiPanel extends StatefulWidget {
  const EmojiPanel({super.key, required this.recent, required this.onSelected});

  final List<Emoji> recent;
  final ValueChanged<Emoji> onSelected;

  @override
  State<EmojiPanel> createState() => _EmojiPanelState();
}

Future<void> showEmojiPanel(
  BuildContext context, {
  required List<Emoji> recent,
  required ValueChanged<Emoji> onSelected,
}) async {
  var recentItems = List<Emoji>.of(recent);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) {
        final media = MediaQuery.of(context);
        final height = ((media.size.height - media.viewInsets.bottom) * 0.65)
            .clamp(180.0, 480.0);
        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SizedBox(
                  height: height,
                  child: EmojiPanel(
                    recent: recentItems,
                    onSelected: (emoji) {
                      onSelected(emoji);
                      setSheetState(() {
                        recentItems = [
                          emoji,
                          ...recentItems.where(
                            (item) => item.emoji != emoji.emoji,
                          ),
                        ].take(40).toList();
                      });
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _EmojiPanelState extends State<EmojiPanel> {
  Category? _category = Category.smileysAndEmotion;
  String _query = '';

  List<Emoji> get _results {
    final query = _normalize(_query.trim());
    if (query.isNotEmpty) {
      final terms = query
          .split(RegExp(r'\s+'))
          .map((term) => _translations[term] ?? term);
      return UnicodeEmojis.allEmojis.where((emoji) {
        final words =
            '${emoji.name} ${emoji.shortNames.join(' ')} ${emoji.subcategory}'
                .toLowerCase();
        return terms.every(words.contains) || emoji.emoji == query;
      }).toList();
    }
    if (_category == null) return widget.recent;
    return UnicodeEmojis.allEmojis
        .where((emoji) => emoji.category == _category)
        .toList();
  }

  Future<void> _chooseVariant(Emoji emoji) async {
    final variants = emoji.skinVariations;
    if (variants == null || variants.isEmpty) return;
    final selected = await showDialog<Emoji>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Variantes de emoji'),
        content: SingleChildScrollView(
          child: Wrap(
            children: [
              for (final variant in [emoji, ...variants])
                TextButton(
                  onPressed: () => Navigator.of(context).pop(variant),
                  child: Text(
                    variant.emoji,
                    style: const TextStyle(fontSize: 26),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) widget.onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar emoji',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        if (_query.trim().isEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Tooltip(
                  message: 'Recientes',
                  child: IconButton(
                    isSelected: _category == null,
                    onPressed: () => setState(() => _category = null),
                    icon: const Icon(Icons.history),
                    selectedIcon: const Icon(Icons.history, color: Colors.blue),
                  ),
                ),
                for (final category in Category.values)
                  Tooltip(
                    message: _labels[category]!,
                    child: IconButton(
                      isSelected: _category == category,
                      onPressed: () => setState(() => _category = category),
                      icon: Icon(_icons[category]),
                      selectedIcon: Icon(_icons[category], color: Colors.blue),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: results.isEmpty
              ? Center(
                  child: Text(
                    _category == null && _query.isEmpty
                        ? 'Aún no hay emojis recientes.'
                        : 'No se encontraron emojis.',
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 48,
                    mainAxisExtent: 44,
                  ),
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final emoji = results[index];
                    return Tooltip(
                      message: emoji.name,
                      child: InkWell(
                        onTap: () => widget.onSelected(emoji),
                        onLongPress: emoji.skinVariations == null
                            ? null
                            : () => _chooseVariant(emoji),
                        onSecondaryTap: emoji.skinVariations == null
                            ? null
                            : () => _chooseVariant(emoji),
                        child: Center(
                          child: Text(
                            emoji.emoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Mantén pulsado o haz clic derecho para ver variantes.'),
        ),
      ],
    );
  }
}
