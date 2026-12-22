import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presence/presentation/connection_controller.dart';
import '../data/conversation_repository_provider.dart';
import '../domain/conversation_models.dart';
import '../domain/conversation_repository.dart';

class ConversationListState {
  const ConversationListState({
    this.items = const [],
    this.hasMore = false,
    this.loading = true,
    this.failed = false,
  });

  final List<ConversationRecord> items;
  final bool hasMore;
  final bool loading;
  final bool failed;

  ConversationRecord? byId(String? id) {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}

final conversationListControllerProvider =
    NotifierProvider.autoDispose<
      ConversationListController,
      ConversationListState
    >(ConversationListController.new);

/// Lista de conversaciones paginada y sincronizada en tiempo real.
class ConversationListController extends Notifier<ConversationListState> {
  ConversationUnsubscribe? _unsubscribe;
  int _nextPage = 1;
  bool _refreshing = false;
  bool _refreshAgain = false;

  ConversationRepository get _repository =>
      ref.read(conversationRepositoryProvider);

  @override
  ConversationListState build() {
    ref.onDispose(_cancel);
    ref.listen(
      connectionControllerProvider.select((connection) => connection.session),
      (_, _) {
        unawaited(_subscribe());
        unawaited(refresh());
      },
    );
    Future<void>.microtask(() {
      if (ref.mounted) {
        unawaited(_subscribe());
        unawaited(refresh());
      }
    });
    return const ConversationListState();
  }

  /// Actualiza la primera página sin descartar las ya cargadas. Los avisos que
  /// lleguen durante una actualización se agrupan en una sola repetición.
  Future<void> refresh() async {
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    do {
      _refreshAgain = false;
      await _load(1);
    } while (_refreshAgain && ref.mounted);
    _refreshing = false;
  }

  Future<void> loadMore() async {
    if (!state.loading) {
      await _load(_nextPage);
    }
  }

  Future<void> _load(int page) async {
    state = ConversationListState(
      items: state.items,
      hasMore: state.hasMore,
      loading: true,
    );
    try {
      final result = await _repository.conversations(page);
      if (!ref.mounted) {
        return;
      }
      final ids = {for (final item in result.items) item.id};
      final others = state.items.where((item) => !ids.contains(item.id));
      final firstLoad = _nextPage == 1;
      final advances = page == _nextPage;
      if (advances) {
        _nextPage++;
      }
      state = ConversationListState(
        items: page == 1
            ? [...result.items, if (!firstLoad) ...others]
            : [...others, ...result.items],
        hasMore: advances ? result.hasMore : state.hasMore,
        loading: false,
      );
    } catch (_) {
      if (ref.mounted) {
        state = ConversationListState(
          items: state.items,
          hasMore: state.hasMore,
          loading: false,
          failed: true,
        );
      }
    }
  }

  Future<void> _subscribe() async {
    _cancel();
    try {
      final unsubscribe = await _repository.subscribeConversations(() {
        if (ref.mounted) {
          unawaited(refresh());
        }
      });
      if (!ref.mounted) {
        await unsubscribe().catchError((_) {});
        return;
      }
      _cancel();
      _unsubscribe = unsubscribe;
    } catch (_) {
      // Se reintenta al abrirse el siguiente canal de tiempo real.
    }
  }

  void _cancel() {
    final unsubscribe = _unsubscribe;
    _unsubscribe = null;
    if (unsubscribe != null) {
      unawaited(unsubscribe().catchError((_) {}));
    }
  }
}
