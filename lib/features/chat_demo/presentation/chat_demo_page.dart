import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unicode_emojis/unicode_emojis.dart';

import '../domain/demo_conversations.dart';
import '../../conversations/presentation/widgets/emoji_panel.dart';

class ChatDemoPage extends ConsumerStatefulWidget {
  const ChatDemoPage({super.key});

  @override
  ConsumerState<ChatDemoPage> createState() => _ChatDemoPageState();
}

class _ChatDemoPageState extends ConsumerState<ChatDemoPage> {
  String? _selected;
  String _query = '';
  final _drafts = <String, String>{};
  List<Emoji> _recentEmoji = [];
  final _composer = TextEditingController();

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  void _select(String id, String? currentId) {
    if (currentId != id) {
      if (currentId != null) _drafts[currentId] = _composer.text;
      final draft = _drafts[id] ?? '';
      _composer.value = TextEditingValue(
        text: draft,
        selection: TextSelection.collapsed(offset: draft.length),
      );
    }
    setState(() => _selected = id);
  }

  void _backToList(String id) {
    _drafts[id] = _composer.text;
    _composer.clear();
    setState(() => _selected = null);
  }

  void _insertEmoji(String emoji) {
    final value = _composer.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    _composer.value = TextEditingValue(
      text: value.text.replaceRange(start, end, emoji),
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  void _openEmojiPanel(String conversationId) {
    FocusScope.of(context).unfocus();
    showEmojiPanel(
      context,
      recent: _recentEmoji,
      onSelected: (emoji) {
        if (!mounted) return;
        setState(() {
          _selected ??= conversationId;
          _recentEmoji = [
            emoji,
            ..._recentEmoji.where((item) => item.emoji != emoji.emoji),
          ].take(40).toList();
        });
        _insertEmoji(emoji.emoji);
      },
    );
  }

  void _send(String id) {
    if (_composer.text.trim().isEmpty) return;
    ref.read(demoConversationsProvider.notifier).send(id, _composer.text);
    _composer.clear();
    _drafts.remove(id);
  }

  @override
  Widget build(BuildContext context) {
    final conversations = ref.watch(demoConversationsProvider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Chat de muestra'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            final selectedId =
                _selected ?? (wide ? conversations.first.id : null);
            final selected = selectedId == null
                ? null
                : conversations.firstWhere((item) => item.id == selectedId);
            final list = _ConversationList(
              conversations: conversations,
              selectedId: selectedId,
              query: _query,
              onQueryChanged: (value) => setState(() => _query = value),
              onSelect: (id) => _select(id, selectedId),
            );
            final chat = selected == null
                ? const SizedBox.shrink()
                : _ChatPanel(
                    conversation: selected,
                    composer: _composer,
                    onSend: () => _send(selected.id),
                    onChanged: () {
                      if (_selected == null) {
                        setState(() => _selected = selected.id);
                      }
                    },
                    onEmoji: () => _openEmojiPanel(selected.id),
                    onBack: wide ? null : () => _backToList(selected.id),
                  );
            if (wide) {
              return Row(
                children: [
                  SizedBox(width: 280, child: list),
                  const VerticalDivider(width: 1),
                  Expanded(child: chat),
                ],
              );
            }
            return selected == null ? list : chat;
          },
        ),
      ),
    );
  }
}

class _ConversationList extends StatelessWidget {
  const _ConversationList({
    required this.conversations,
    required this.selectedId,
    required this.query,
    required this.onQueryChanged,
    required this.onSelect,
  });

  final List<DemoConversation> conversations;
  final String? selectedId;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final matches = conversations
        .where(
          (item) =>
              item.name.toLowerCase().contains(query.trim().toLowerCase()),
        )
        .toList();
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Conversaciones',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextFormField(
            initialValue: query,
            onChanged: onQueryChanged,
            decoration: const InputDecoration(
              hintText: 'Buscar conversación',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No hay conversaciones que coincidan.'),
          ),
        for (final conversation in matches)
          ListTile(
            selected: selectedId == conversation.id,
            leading: CircleAvatar(child: Text(conversation.name[0])),
            title: Text(conversation.name),
            subtitle: Text(
              conversation.messages.last.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => onSelect(conversation.id),
          ),
      ],
    );
  }
}

class _ChatPanel extends StatelessWidget {
  const _ChatPanel({
    required this.conversation,
    required this.composer,
    required this.onSend,
    required this.onChanged,
    required this.onEmoji,
    this.onBack,
  });

  final DemoConversation conversation;
  final TextEditingController composer;
  final VoidCallback onSend;
  final VoidCallback onChanged;
  final VoidCallback onEmoji;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        ListTile(
          leading: onBack == null
              ? CircleAvatar(child: Text(conversation.name[0]))
              : IconButton(
                  tooltip: 'Conversaciones',
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back),
                ),
          title: Text(conversation.name),
          subtitle: const Text('Conversación de ejemplo'),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.all(16),
            itemCount: conversation.messages.length,
            itemBuilder: (context, index) {
              final message = conversation
                  .messages[conversation.messages.length - 1 - index];
              final time = TimeOfDay.fromDateTime(message.created)
                  .format(context);
              return Align(
                alignment: message.isMine
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 360),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: message.isMine
                        ? theme.colorScheme.primaryContainer
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(message.text),
                      const SizedBox(height: 4),
                      Text(time, style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: composer,
                  onChanged: (_) => onChanged(),
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Escribe un mensaje',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Añadir emoji',
                icon: const Icon(Icons.emoji_emotions_outlined),
                onPressed: onEmoji,
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: onSend, child: const Text('Enviar')),
            ],
          ),
        ),
      ],
    );
  }
}
