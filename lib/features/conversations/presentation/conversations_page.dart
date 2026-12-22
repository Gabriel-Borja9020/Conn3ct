import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design/seraph_design.dart';
import '../../presence/presentation/connection_controller.dart';
import '../../settings/presentation/settings_dialog.dart';
import '../../users/presentation/user_search_controller.dart';
import '../../users/presentation/user_search_panel.dart';
import '../domain/conversation_models.dart';
import 'chat_controller.dart';
import 'conversation_list_controller.dart';
import 'widgets/chat_view.dart';
import 'widgets/connection_banner.dart';
import 'widgets/conversation_list.dart';

/// Pantalla principal: búsqueda, lista de conversaciones y chat abierto.
class ConversationsPage extends ConsumerStatefulWidget {
  const ConversationsPage({super.key});

  @override
  ConsumerState<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends ConsumerState<ConversationsPage> {
  final _searchController = TextEditingController();
  ConversationRecord? _selected;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(userSearchControllerProvider.notifier).clear();
  }

  void _handleConversationStarted(ConversationRecord conversation) {
    _clearSearch();
    ref.read(conversationListControllerProvider.notifier).refresh();
    setState(() => _selected = conversation);
  }

  void _refresh() {
    ref.read(connectionControllerProvider.notifier).checkNow();
    ref.read(conversationListControllerProvider.notifier).refresh();
    final selected = _selected;
    if (selected != null) {
      ref.read(chatControllerProvider(selected.id).notifier).sync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final searching = ref.watch(
      userSearchControllerProvider.select(
        (search) => search.phase != UserSearchPhase.idle,
      ),
    );
    // La lista aporta la versión más reciente del nombre y la foto.
    final selected =
        ref.watch(
          conversationListControllerProvider.select(
            (list) => list.byId(_selected?.id),
          ),
        ) ??
        _selected;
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
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const ConnectionBanner(),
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
                        final list = ConversationList(
                          selectedId: selected?.id,
                          onSelected: (conversation) =>
                              setState(() => _selected = conversation),
                        );
                        final chat = selected == null
                            ? const _ConversationPlaceholder()
                            : ChatView(
                                key: ValueKey(selected.id),
                                conversation: selected,
                                onBack: wide
                                    ? null
                                    : () => setState(() => _selected = null),
                              );
                        if (wide) {
                          return Row(
                            children: [
                              SizedBox(width: 320, child: list),
                              const VerticalDivider(width: 1),
                              Expanded(child: chat),
                            ],
                          );
                        }
                        return selected == null ? list : chat;
                      },
                    ),
            ),
          ],
        ),
      ),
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
