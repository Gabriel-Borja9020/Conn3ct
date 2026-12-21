import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/conversation_repository.dart';

class ConversationsPage extends ConsumerStatefulWidget {
  const ConversationsPage({super.key});

  @override
  ConsumerState<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends ConsumerState<ConversationsPage> {
  String? _selected;
  int _refresh = 0;

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(conversationRepositoryProvider);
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            final selected = _selected;
            final list = _PagedRecords<ConversationRecord>(
              key: ValueKey('conversations-$_refresh'),
              fetch: repository.conversations,
              emptyText: 'No hay conversaciones disponibles.',
              itemBuilder: (context, item) => ListTile(
                selected: item.id == _selected,
                leading: const CircleAvatar(child: Icon(Icons.forum_outlined)),
                title: Text('Conversación ${item.id}'),
                subtitle: item.lastActivity == null
                    ? null
                    : Text(
                        'Actividad ${item.lastActivity!.toString().split('.').first}',
                      ),
                onTap: () => setState(() => _selected = item.id),
              ),
            );
            final history = selected == null
                ? const Center(child: Text('Selecciona una conversación.'))
                : Column(
                    children: [
                      ListTile(
                        leading: wide
                            ? null
                            : IconButton(
                                tooltip: 'Conversaciones',
                                onPressed: () =>
                                    setState(() => _selected = null),
                                icon: const Icon(Icons.arrow_back),
                              ),
                        title: Text('Conversación $selected'),
                        subtitle: const Text(
                          'Mensajes en orden de identificador',
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: _PagedRecords<MessageRecord>(
                          key: ValueKey('messages-$selected-$_refresh'),
                          fetch: (page) => repository.messages(selected, page),
                          emptyText: 'No hay mensajes disponibles.',
                          itemBuilder: (context, item) => ListTile(
                            title: Text(item.content),
                            subtitle: Text('Remitente ${item.senderId}'),
                          ),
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
