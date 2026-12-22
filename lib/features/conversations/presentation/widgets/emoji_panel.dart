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

// Emojis added up to Emoji 12.0 (Unicode 12). This keeps the catalog large
// while using glyphs available in Segoe UI Emoji (Windows 10/11) and Noto
// Color Emoji (Android 10+), avoiding missing-glyph boxes on both platforms.
const _maxCompatibleEmojiVersion = 12.0;

bool _isCompatibleEmoji(Emoji emoji) {
  final version = double.tryParse(emoji.addedIn);
  return version != null && version <= _maxCompatibleEmojiVersion;
}

/// Catálogo de emojis compatible con Windows y Android.
final List<Emoji> compatibleEmojis = UnicodeEmojis.allEmojis
    .where(_isCompatibleEmoji)
    .toList(growable: false);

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
  'llama': 'fire',
  'perro': 'dog',
  'gato': 'cat',
  'cafe': 'coffee',
  'pizza': 'pizza',
  'mano': 'hand',
  'pulgar': 'thumbs',
  'pulgar arriba': 'thumbs up',
  'pulgar abajo': 'thumbs down',
  'fiesta': 'party',
  'beso': 'kiss',
  'abrazo': 'hug',
  'aplauso': 'clap',
  'gracias': 'folded hands',
  'rezo': 'folded hands',
  'guino': 'wink',
  'ojo': 'eye',
  'sol': 'sun',
  'luna': 'moon',
  'nube': 'cloud',
  'lluvia': 'rain',
  'nieve': 'snow',
  'avion': 'airplane',
  'coche': 'car',
  'casa': 'house',
  'arbol': 'tree',
  'flor': 'flower',
  'rosa': 'rose',
  'regalo': 'gift',
  'estrella': 'star',
  'comida': 'food',
  'hamburguesa': 'hamburger',
  'cerveza': 'beer',
  'vino': 'wine',
  'tarta': 'cake',
  'helado': 'ice cream',
  'fruta': 'fruit',
  'enfadado': 'angry',
  'enojado': 'angry',
  'sorpresa': 'surprised',
  'pensativo': 'thinking',
  'dormido': 'sleeping',
  'enfermo': 'sick',
  'bien': 'check mark',
  'mal': 'cross mark',
  'prohibido': 'prohibited',
  'flecha': 'arrow',
  'leon': 'lion',
  'tigre': 'tiger',
  'oso': 'bear',
  'pajaro': 'bird',
  'pez': 'fish',
  'mariposa': 'butterfly',
  'raton': 'mouse',
  'puno': 'fist',
  'saludo': 'waving hand',
  'te': 'tea',
  'tren': 'train',
  'barco': 'ship',
  'bici': 'bicycle',
  'futbol': 'soccer',
  'baloncesto': 'basketball',
  'musica': 'musical note',
  'nota': 'musical note',
  'camara': 'camera',
  'telefono': 'telephone',
  'ordenador': 'computer',
  'libro': 'book',
  'lapiz': 'pencil',
  'papel': 'paper',
  'reloj': 'clock',
  'dinero': 'money',
  'cohete': 'rocket',
  'corona': 'crown',
  'anillo': 'ring',
  'llave': 'key',
  'bandera': 'flag',
  'espana': 'flag spain',
  'mexico': 'flag mexico',
  'argentina': 'flag argentina',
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
      return compatibleEmojis.where((emoji) {
        final words =
            '${emoji.name} ${emoji.shortNames.join(' ')} ${emoji.subcategory}'
                .toLowerCase();
        return terms.every(words.contains) || emoji.emoji == query;
      }).toList();
    }
    if (_category == null) return widget.recent;
    return compatibleEmojis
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
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Text(
            '${compatibleEmojis.length} emojis compatibles con Windows y '
            'Android. Mantén pulsado o haz clic derecho para ver variantes.',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
