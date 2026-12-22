import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unicode_emojis/unicode_emojis.dart';

import '../../../core/errors/app_error.dart';
import '../../../design/seraph_design.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../chat_demo/presentation/emoji_panel.dart';
import '../../invitations/presentation/settings_dialog.dart';
import '../../users/presentation/user_search_controller.dart';
import '../../users/presentation/user_search_panel.dart';
import '../data/conversation_repository.dart';

const _quickReactions = <(String, String)>[
  ('👍', 'Me gusta'),
  ('❤️', 'Me encanta'),
  ('😂', 'Me divierte'),
  ('😮', 'Me sorprende'),
  ('😢', 'Me entristece'),
  ('🙏', 'Gracias'),
];

class ConversationsPage extends ConsumerStatefulWidget {
  const ConversationsPage({super.key});

  @override
  ConsumerState<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends ConsumerState<ConversationsPage> {
  final _searchController = TextEditingController();
  final _messageController = TextEditingController();
  String? _selected;
  String? _selectedTitle;
  int _refresh = 0;
  bool _sendingMessage = false;
  String? _sendError;
  String? _actionError;
  final Set<String> _busyMessages = {};
  List<Emoji> _recentEmoji = [];
  ConversationUnsubscribe? _unsubscribeConversations;
  ConversationUnsubscribe? _unsubscribeMessages;
  int _messageWatchToken = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_watchConversations());
  }

  @override
  void dispose() {
    _messageWatchToken++;
    final unsubscribeMessages = _unsubscribeMessages;
    _unsubscribeMessages = null;
    if (unsubscribeMessages != null) {
      unawaited(unsubscribeMessages());
    }
    final unsubscribeConversations = _unsubscribeConversations;
    _unsubscribeConversations = null;
    if (unsubscribeConversations != null) {
      unawaited(unsubscribeConversations());
    }
    _searchController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _watchConversations() async {
    try {
      final unsubscribe = await ref
          .read(conversationRepositoryProvider)
          .subscribeConversations(_onRealtimeConversationChange);
      if (!mounted) {
        await unsubscribe();
        return;
      }
      _unsubscribeConversations = unsubscribe;
    } catch (_) {
      // La actualización manual sigue disponible si realtime no conecta.
    }
  }

  void _onRealtimeConversationChange() {
    if (!mounted) {
      return;
    }
    setState(() => _refresh++);
  }

  Future<void> _watchMessages(String conversationId) async {
    final token = ++_messageWatchToken;
    final previous = _unsubscribeMessages;
    _unsubscribeMessages = null;
    if (previous != null) {
      unawaited(previous());
    }
    try {
      final unsubscribe = await ref
          .read(conversationRepositoryProvider)
          .subscribeMessages(conversationId, (message) {
            if (!mounted ||
                token != _messageWatchToken ||
                _selected != conversationId) {
              return;
            }
            setState(() => _refresh++);
          });
      if (!mounted || token != _messageWatchToken) {
        await unsubscribe();
        return;
      }
      _unsubscribeMessages = unsubscribe;
    } catch (_) {
      // El historial sigue actualizándose con el botón de actualizar.
    }
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(userSearchControllerProvider.notifier).clear();
  }

  void _selectConversation(ConversationRecord conversation) {
    setState(() {
      _selected = conversation.id;
      _selectedTitle = conversation.title;
      _sendError = null;
      _actionError = null;
    });
    unawaited(_watchMessages(conversation.id));
  }

  void _handleConversationStarted(ConversationRecord conversation) {
    _clearSearch();
    setState(() => _refresh++);
    _selectConversation(conversation);
  }

  void _insertEmoji(String emoji) {
    final value = _messageController.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    _messageController.value = TextEditingValue(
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

  Future<void> _sendMessage(String conversationId) async {
    if (_sendingMessage) {
      return;
    }
    final content = _messageController.text.trim();
    if (content.isEmpty) {
      return;
    }
    setState(() {
      _sendingMessage = true;
      _sendError = null;
    });
    try {
      await ref
          .read(conversationRepositoryProvider)
          .sendMessage(conversationId, content);
      if (!mounted) {
        return;
      }
      _messageController.clear();
      setState(() {
        _sendingMessage = false;
        _refresh++;
      });
    } on AppError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sendingMessage = false;
        _sendError = error.userMessage;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sendingMessage = false;
        _sendError = const UnexpectedError().userMessage;
      });
    }
  }

  Future<void> _runMessageAction(
    String messageId,
    Future<void> Function() action,
  ) async {
    if (_busyMessages.contains(messageId)) {
      return;
    }
    setState(() {
      _busyMessages.add(messageId);
      _actionError = null;
    });
    try {
      await action();
      if (!mounted) {
        return;
      }
      setState(() => _refresh++);
    } on AppError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _actionError = error.userMessage);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _actionError = const UnexpectedError().userMessage);
    } finally {
      if (mounted) {
        setState(() => _busyMessages.remove(messageId));
      }
    }
  }

  Future<void> _toggleReaction(MessageRecord message, String emoji) {
    final repository = ref.read(conversationRepositoryProvider);
    return _runMessageAction(
      message.id,
      () => repository.toggleReaction(message.id, emoji),
    );
  }

  Future<void> _togglePinned(MessageRecord message) {
    final repository = ref.read(conversationRepositoryProvider);
    return _runMessageAction(
      message.id,
      () => repository.setPinned(message.id, !message.pinned),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(conversationRepositoryProvider);
    final searchState = ref.watch(userSearchControllerProvider);
    final authState = ref.watch(authControllerProvider);
    final currentUserId = authState is AuthAuthenticated
        ? authState.user.id
        : '';
    final searching = searchState.phase != UserSearchPhase.idle;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Conversaciones'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () => setState(() => _refresh++),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('user-search-field'),
                      controller: _searchController,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) => ref
                          .read(userSearchControllerProvider.notifier)
                          .onQueryChanged(value),
                      decoration: InputDecoration(
                        labelText: 'Buscar usuarios',
                        hintText: 'Identificador público',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _searchController,
                          builder: (context, value, _) {
                            if (value.text.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return IconButton(
                              tooltip: 'Limpiar búsqueda',
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.clear),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    key: const ValueKey('settings-button'),
                    tooltip: 'Configuración',
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const SettingsDialog(),
                    ),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: searching
                  ? UserSearchPanel(
                      onConversationStarted: _handleConversationStarted,
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 760;
                        final selected = _selected;
                        final list = _PagedRecords<ConversationRecord>(
                          key: ValueKey('conversations-$_refresh'),
                          fetch: repository.conversations,
                          emptyText: 'No hay conversaciones disponibles.',
                          itemBuilder: (context, item) => Padding(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              tileColor: Colors.white,
                              selectedTileColor: const Color(0xffc2ebe4),
                              selected: item.id == _selected,
                              leading: const CircleAvatar(
                                backgroundColor: SeraphDesign.paper,
                                foregroundColor: SeraphDesign.ocean,
                                child: Icon(Icons.forum_outlined),
                              ),
                              title: Text(item.title),
                              subtitle: item.lastMessage.isNotEmpty
                                  ? Text(
                                      item.lastMessage,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    )
                                  : item.lastActivity == null
                                  ? null
                                  : Text(
                                      'Actividad ${item.lastActivity!.toString().split('.').first}',
                                    ),
                              onTap: () => _selectConversation(item),
                            ),
                          ),
                        );
                        final history = selected == null
                            ? const _ConversationPlaceholder()
                            : Column(
                                children: [
                                  ListTile(
                                    leading: wide
                                        ? null
                                        : IconButton(
                                            tooltip: 'Conversaciones',
                                            onPressed: () => setState(
                                              () => _selected = null,
                                            ),
                                            icon: const Icon(Icons.arrow_back),
                                          ),
                                    title: Text(
                                      _selectedTitle ??
                                          'Conversación $selected',
                                    ),
                                  ),
                                  const Divider(height: 1),
                                  _PinnedMessages(
                                    repository: repository,
                                    conversationId: selected,
                                    refresh: _refresh,
                                    busyMessages: _busyMessages,
                                    onUnpin: _togglePinned,
                                  ),
                                  Expanded(
                                    child: _PagedRecords<MessageRecord>(
                                      key: ValueKey(
                                        'messages-$selected-$_refresh',
                                      ),
                                      fetch: (page) =>
                                          repository.messages(selected, page),
                                      emptyText: 'No hay mensajes disponibles.',
                                      itemBuilder: (context, item) =>
                                          _MessageBubble(
                                            message: item,
                                            currentUserId: currentUserId,
                                            busy: _busyMessages.contains(
                                              item.id,
                                            ),
                                            onReact: (emoji) =>
                                                _toggleReaction(item, emoji),
                                            onTogglePin: () =>
                                                _togglePinned(item),
                                          ),
                                    ),
                                  ),
                                  if (_actionError != null)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        0,
                                      ),
                                      child: Text(
                                        _actionError!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .error,
                                            ),
                                      ),
                                    ),
                                  if (_sendError != null)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        0,
                                      ),
                                      child: Text(
                                        _sendError!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .error,
                                            ),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      8,
                                      12,
                                      12,
                                    ),
                                    child: Row(
                                      children: [
                                        IconButton(
                                          key: const ValueKey(
                                            'emoji-composer-button',
                                          ),
                                          tooltip: 'Añadir emoji',
                                          onPressed: _sendingMessage
                                              ? null
                                              : _openEmojiPanel,
                                          icon: const Icon(
                                            Icons.emoji_emotions_outlined,
                                          ),
                                        ),
                                        Expanded(
                                          child: TextField(
                                            key: const ValueKey(
                                              'message-composer',
                                            ),
                                            controller: _messageController,
                                            enabled: !_sendingMessage,
                                            minLines: 1,
                                            maxLines: 4,
                                            textInputAction:
                                                TextInputAction.send,
                                            onSubmitted: (_) =>
                                                _sendMessage(selected),
                                            decoration: const InputDecoration(
                                              hintText: 'Escribe un mensaje',
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        FilledButton(
                                          key: const ValueKey(
                                            'send-message-button',
                                          ),
                                          onPressed: _sendingMessage
                                              ? null
                                              : () => _sendMessage(selected),
                                          child: _sendingMessage
                                              ? const SizedBox.square(
                                                  dimension: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                )
                                              : const Text('Enviar'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                        if (wide) {
                          return Row(
                            children: [
                              SizedBox(width: 320, child: list),
                              const VerticalDivider(width: 1),
                              Expanded(child: history),
                            ],
                          );
                        }
                        return _selected == null ? list : history;
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.currentUserId,
    required this.busy,
    required this.onReact,
    required this.onTogglePin,
  });

  final MessageRecord message;
  final String currentUserId;
  final bool busy;
  final ValueChanged<String> onReact;
  final VoidCallback onTogglePin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mine = currentUserId.isNotEmpty && message.senderId == currentUserId;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: mine ? const Color(0xffd9f2ee) : Colors.white,
          border: Border.all(color: SeraphDesign.line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(message.content),
                  ),
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  key: ValueKey('message-menu-${message.id}'),
                  tooltip: 'Opciones del mensaje',
                  enabled: !busy,
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  onSelected: (value) {
                    if (value == 'pin') {
                      onTogglePin();
                    } else {
                      onReact(value);
                    }
                  },
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.more_horiz),
                  itemBuilder: (context) => [
                    for (final reaction in _quickReactions)
                      PopupMenuItem<String>(
                        value: reaction.$1,
                        child: Row(
                          children: [
                            Text(
                              reaction.$1,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 10),
                            Text(reaction.$2),
                          ],
                        ),
                      ),
                    const PopupMenuDivider(),
                    PopupMenuItem<String>(
                      value: 'pin',
                      child: Row(
                        children: [
                          Icon(
                            message.pinned
                                ? Icons.push_pin_outlined
                                : Icons.push_pin,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            message.pinned ? 'Dejar de fijar' : 'Fijar mensaje',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (message.pinned)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.push_pin,
                      size: 14,
                      color: SeraphDesign.ocean,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Fijado',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: SeraphDesign.ocean,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            if (message.reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in message.reactions.entries)
                      if (entry.value.isNotEmpty)
                        ActionChip(
                          key: ValueKey('reaction-${message.id}-${entry.key}'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor:
                              message.hasUserReaction(entry.key, currentUserId)
                              ? const Color(0xffc2ebe4)
                              : SeraphDesign.paper,
                          onPressed: busy ? null : () => onReact(entry.key),
                          label: Text('${entry.key} ${entry.value.length}'),
                        ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PinnedMessages extends StatefulWidget {
  const _PinnedMessages({
    required this.repository,
    required this.conversationId,
    required this.refresh,
    required this.busyMessages,
    required this.onUnpin,
  });

  final ConversationRepository repository;
  final String conversationId;
  final int refresh;
  final Set<String> busyMessages;
  final ValueChanged<MessageRecord> onUnpin;

  @override
  State<_PinnedMessages> createState() => _PinnedMessagesState();
}

class _PinnedMessagesState extends State<_PinnedMessages> {
  late Future<RecordsPage<MessageRecord>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _PinnedMessages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId != widget.conversationId ||
        oldWidget.refresh != widget.refresh) {
      _load();
    }
  }

  void _load() {
    _future = widget.repository.pinnedMessages(widget.conversationId);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<RecordsPage<MessageRecord>>(
      future: _future,
      builder: (context, snapshot) {
        final items = snapshot.data?.items ?? const <MessageRecord>[];
        if (snapshot.connectionState != ConnectionState.done || items.isEmpty) {
          return const SizedBox.shrink();
        }
        return Container(
          key: const ValueKey('pinned-messages'),
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            color: SeraphDesign.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SeraphDesign.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.push_pin,
                    size: 16,
                    color: SeraphDesign.ocean,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Mensajes fijados',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: SeraphDesign.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (final message in items)
                Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          message.content,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('unpin-${message.id}'),
                      tooltip: 'Dejar de fijar',
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      onPressed: widget.busyMessages.contains(message.id)
                          ? null
                          : () => widget.onUnpin(message),
                      icon: const Icon(Icons.push_pin_outlined),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ConversationPlaceholder extends StatelessWidget {
  const _ConversationPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.forum_outlined,
              size: 44,
              color: SeraphDesign.ocean,
            ),
            const SizedBox(height: 16),
            Text(
              'Selecciona una conversación.',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Aquí verás su historial de mensajes.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PagedRecords<T> extends StatefulWidget {
  const _PagedRecords({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    required this.emptyText,
  });

  final Future<RecordsPage<T>> Function(int page) fetch;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyText;

  @override
  State<_PagedRecords<T>> createState() => _PagedRecordsState<T>();
}

class _PagedRecordsState<T> extends State<_PagedRecords<T>> {
  final _items = <T>[];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final result = await widget.fetch(_nextPage);
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
        _nextPage++;
        _hasMore = result.hasMore;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error) return Center(child: _retry());
    if (_items.isEmpty) return Center(child: Text(widget.emptyText));
    return ListView.builder(
      itemCount: _items.length + (_hasMore || _error ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < _items.length) {
          return widget.itemBuilder(context, _items[index]);
        }
        if (_loading) return const Center(child: CircularProgressIndicator());
        if (_error) return _retry();
        return Center(
          child: TextButton(onPressed: _load, child: const Text('Cargar más')),
        );
      },
    );
  }

  Widget _retry() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('No se pudieron cargar los datos.'),
      TextButton(onPressed: _load, child: const Text('Reintentar')),
    ],
  );
}
