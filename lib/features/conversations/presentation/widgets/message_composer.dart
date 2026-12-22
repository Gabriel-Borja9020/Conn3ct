import 'package:material_ui/material_ui.dart';
import 'package:unicode_emojis/unicode_emojis.dart';

import 'emoji_panel.dart';

/// Campo de escritura con selector de emojis.
///
/// Conserva el texto si [onSend] devuelve `false`.
class MessageComposer extends StatefulWidget {
  const MessageComposer({
    super.key,
    required this.sending,
    required this.onSend,
  });

  final bool sending;
  final Future<bool> Function(String content) onSend;

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  List<Emoji> _recentEmoji = [];

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (await widget.onSend(_controller.text) && mounted) {
      _controller.clear();
      _focusNode.requestFocus();
    }
  }

  void _insertEmoji(String emoji) {
    final value = _controller.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    _controller.value = TextEditingValue(
      text: value.text.replaceRange(start, end, emoji),
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  void _openEmojiPanel() {
    FocusScope.of(context).unfocus();
    showEmojiPanel(
      context,
      recent: _recentEmoji,
      onSelected: (emoji) {
        if (!mounted) return;
        setState(() {
          _recentEmoji = [
            emoji,
            ..._recentEmoji.where((item) => item.emoji != emoji.emoji),
          ].take(40).toList();
        });
        _insertEmoji(emoji.emoji);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sending = widget.sending;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('emoji-composer-button'),
            tooltip: 'Añadir emoji',
            onPressed: sending ? null : _openEmojiPanel,
            icon: const Icon(Icons.emoji_emotions_outlined),
          ),
          Expanded(
            child: TextField(
              key: const ValueKey('message-composer'),
              controller: _controller,
              focusNode: _focusNode,
              readOnly: sending,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(hintText: 'Escribe un mensaje'),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const ValueKey('send-message-button'),
            onPressed: sending ? null : _send,
            child: sending
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Enviar'),
          ),
        ],
      ),
    );
  }
}
