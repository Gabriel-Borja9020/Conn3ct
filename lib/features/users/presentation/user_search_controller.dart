import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../data/user_directory_repository_provider.dart';
import '../domain/public_user.dart';

/// Tiempo de espera antes de consultar al servidor tras una pulsación.
final userSearchDebounceProvider = Provider<Duration>((ref) {
  return const Duration(milliseconds: 350);
});

enum UserSearchPhase { idle, loading, success, failure }

/// Estado de la búsqueda de usuarios.
class UserSearchState {
  const UserSearchState({
    this.query = '',
    this.items = const <PublicUser>[],
    this.page = 1,
    this.hasMore = false,
    this.phase = UserSearchPhase.idle,
    this.errorMessage,
    this.retryable = true,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final String query;
  final List<PublicUser> items;
  final int page;
  final bool hasMore;
  final UserSearchPhase phase;
  final String? errorMessage;
  final bool retryable;
  final bool loadingMore;
  final String? loadMoreError;
}

/// Normaliza el identificador público escrito por el usuario.
String normalizePublicIdQuery(String raw) {
  var value = raw.trim().toLowerCase();
  if (value.startsWith('@')) {
    value = value.substring(1);
  }
  return value;
}

final _publicIdPattern = RegExp(r'^[a-z0-9_]{1,20}$');

/// Controlador de búsqueda con debounce y paginación incremental.
final userSearchControllerProvider =
    NotifierProvider.autoDispose<UserSearchController, UserSearchState>(
      UserSearchController.new,
    );

class UserSearchController extends Notifier<UserSearchState> {
  Timer? _debounce;
  int _requestToken = 0;
  late Duration _debounceDuration;

  @override
  UserSearchState build() {
    _debounceDuration = ref.read(userSearchDebounceProvider);
    ref.onDispose(() {
      _debounce?.cancel();
      _requestToken++;
    });
    return const UserSearchState();
  }

  void onQueryChanged(String raw) {
    _debounce?.cancel();
    final query = normalizePublicIdQuery(raw);
    final token = ++_requestToken;

    if (query.isEmpty) {
      state = const UserSearchState();
      return;
    }

    if (!_publicIdPattern.hasMatch(query)) {
      state = const UserSearchState(
        phase: UserSearchPhase.failure,
        errorMessage:
            'El identificador público solo admite letras minúsculas, números y '
            'guion bajo (máximo 20 caracteres).',
        retryable: false,
      );
      return;
    }

    state = UserSearchState(query: query, phase: UserSearchPhase.loading);
    _debounce = Timer(
      _debounceDuration,
      () => unawaited(_fetchFirstPage(query, token)),
    );
  }

  void clear() {
    _debounce?.cancel();
    _requestToken++;
    state = const UserSearchState();
  }

  Future<void> retry() async {
    final query = state.query;
    if (query.isEmpty || !_publicIdPattern.hasMatch(query)) {
      return;
    }

    _debounce?.cancel();
    final token = ++_requestToken;
    state = UserSearchState(query: query, phase: UserSearchPhase.loading);
    await _fetchFirstPage(query, token);
  }

  Future<void> _fetchFirstPage(String query, int token) async {
    final repository = ref.read(userDirectoryRepositoryProvider);
    try {
      final result = await repository.search(publicIdQuery: query, page: 1);
      if (!ref.mounted || token != _requestToken) {
        return;
      }
      state = UserSearchState(
        query: query,
        items: result.items,
        page: result.page,
        hasMore: result.hasMore,
        phase: UserSearchPhase.success,
      );
    } on AppError catch (error) {
      _setFailure(query, token, error.userMessage);
    } catch (_) {
      _setFailure(query, token, const UnexpectedError().userMessage);
    }
  }

  void _setFailure(String query, int token, String message) {
    if (!ref.mounted || token != _requestToken) {
      return;
    }
    state = UserSearchState(
      query: query,
      phase: UserSearchPhase.failure,
      errorMessage: message,
      retryable: true,
    );
  }

  Future<void> loadMore() async {
    final current = state;
    if (current.phase != UserSearchPhase.success ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }

    final token = _requestToken;
    state = UserSearchState(
      query: current.query,
      items: current.items,
      page: current.page,
      hasMore: current.hasMore,
      phase: UserSearchPhase.success,
      loadingMore: true,
    );

    final repository = ref.read(userDirectoryRepositoryProvider);
    try {
      final result = await repository.search(
        publicIdQuery: current.query,
        page: current.page + 1,
      );
      if (!ref.mounted || token != _requestToken) {
        return;
      }

      final seenIds = current.items.map((user) => user.id).toSet();
      final merged = <PublicUser>[
        ...current.items,
        ...result.items.where((user) => !seenIds.contains(user.id)),
      ];

      state = UserSearchState(
        query: current.query,
        items: merged,
        page: result.page,
        hasMore: result.hasMore,
        phase: UserSearchPhase.success,
      );
    } on AppError catch (error) {
      _setLoadMoreFailure(current, token, error.userMessage);
    } catch (_) {
      _setLoadMoreFailure(current, token, const UnexpectedError().userMessage);
    }
  }

  void _setLoadMoreFailure(UserSearchState current, int token, String message) {
    if (!ref.mounted || token != _requestToken) {
      return;
    }
    state = UserSearchState(
      query: current.query,
      items: current.items,
      page: current.page,
      hasMore: current.hasMore,
      phase: UserSearchPhase.success,
      loadMoreError: message,
    );
  }
}
