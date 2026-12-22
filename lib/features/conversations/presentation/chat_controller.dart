import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../presence/presentation/connection_controller.dart';
import '../data/conversation_repository_provider.dart';
import '../domain/conversation_models.dart';
import '../domain/conversation_repository.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.pinned = const [],
    this.hasOlder = false,
    this.loading = true,
    this.failed = false,
    this.sending = false,
    this.busyMessages = const {},
    this.error,
  });

  /// Mensajes cargados en orden cronológico.
  final List<MessageRecord> messages;

  /// Mensajes fijados, primero el más reciente en fijarse.
  final List<MessageRecord> pinned;
  final bool hasOlder;
  final bool loading;

  /// La última carga del historial falló.
  final bool failed;
  final bool sending;

  /// Mensajes con una reacción o un fijado en curso.
  final Set<String> busyMessages;

  /// Error del último envío o interacción.
  final String? error;

  ChatState copyWith({
    List<MessageRecord>? messages,
    List<MessageRecord>? pinned,
    bool? hasOlder,
    bool? loading,
    bool? failed,
    bool? sending,
    Set<String>? busyMessages,
    String? Function()? error,
  }) => ChatState(
    messages: messages ?? this.messages,
    pinned: pinned ?? this.pinned,
    hasOlder: hasOlder ?? this.hasOlder,
    loading: loading ?? this.loading,
    failed: failed ?? this.failed,
    sending: sending ?? this.sending,
    busyMessages: busyMessages ?? this.busyMessages,
    error: error == null ? this.error : error(),
  );
}

final chatControllerProvider = NotifierProvider.autoDispose
    .family<ChatController, ChatState, String>(ChatController.new);

/// Historial, envío e interacciones de una conversación.
class ChatController extends Notifier<ChatState> {
  ChatController(this.conversationId);

  static const pageSize = 30;
  static const _maxSyncSize = 200;

  final String conversationId;

  ConversationUnsubscribe? _unsubscribe;
  bool _syncing = false;
  bool _syncAgain = false;
  bool _loadingOlder = false;

  /// Eventos recibidos durante una sincronización: son más recientes que la
  /// respuesta en curso y prevalecen sobre ella.
  final _liveDuringSync = <String, MessageRecord>{};
  ({String id, String content})? _pendingSend;

  ConversationRepository get _repository =>
      ref.read(conversationRepositoryProvider);

  @override
  ChatState build() {
    ref.onDispose(_cancel);
    ref.listen(
      connectionControllerProvider.select((connection) => connection.session),
      (_, _) {
        unawaited(_subscribe());
        unawaited(sync());
      },
    );
    Future<void>.microtask(() {
      if (ref.mounted) {
        unawaited(_subscribe());
        unawaited(sync());
      }
    });
    return const ChatState();
  }

  /// Carga el tramo más reciente y recupera lo perdido sin suscripción.
  Future<void> sync() async {
    if (_syncing) {
      _syncAgain = true;
      return;
    }
    _syncing = true;
    do {
      _syncAgain = false;
      await _syncOnce();
    } while (_syncAgain && ref.mounted);
    _syncing = false;
  }

  Future<void> _syncOnce() async {
    _liveDuringSync.clear();
    state = state.copyWith(loading: true, failed: false);
    try {
      // Abarca lo ya cargado para refrescar también reacciones y fijados.
      final limit = state.messages.length.clamp(pageSize, _maxSyncSize);
      final (page, pinned) = await (
        _repository.messages(conversationId, limit: limit),
        _repository.pinnedMessages(conversationId),
      ).wait;
      if (!ref.mounted) {
        return;
      }
      final fetchedIds = {for (final item in page.items) item.id};
      final overlaps = state.messages.any(
        (item) => fetchedIds.contains(item.id),
      );
      final older = overlaps && page.items.isNotEmpty
          ? state.messages
                .where(
                  (item) => MessageRecord.compare(item, page.items.first) < 0,
                )
                .toList()
          : const <MessageRecord>[];
      final live = Map.of(_liveDuringSync);
      state = state.copyWith(
        messages: [...older, ...page.items],
        pinned: pinned,
        hasOlder: older.isEmpty ? page.hasMore : state.hasOlder,
        loading: false,
      );
      live.values.forEach(_apply);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(loading: false, failed: true);
      }
    }
  }

  /// Carga la página anterior al mensaje más antiguo visible.
  Future<void> loadOlder() async {
    if (_loadingOlder ||
        state.loading ||
        !state.hasOlder ||
        state.messages.isEmpty) {
      return;
    }
    _loadingOlder = true;
    state = state.copyWith(loading: true, failed: false);
    try {
      final page = await _repository.messages(
        conversationId,
        before: state.messages.first,
        limit: pageSize,
      );
      if (ref.mounted) {
        final known = {for (final item in state.messages) item.id};
        state = state.copyWith(
          messages: [
            ...page.items.where((item) => !known.contains(item.id)),
            ...state.messages,
          ],
          hasOlder: page.hasMore,
          loading: _syncing,
        );
      }
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(loading: _syncing, failed: true);
      }
    } finally {
      _loadingOlder = false;
    }
  }

  /// Envía [rawContent]. Devuelve `true` si el servidor lo guardó.
  Future<bool> send(String rawContent) async {
    final content = rawContent.trim();
    if (content.isEmpty || state.sending) {
      return false;
    }
    // Tras un fallo se reutiliza el identificador para no duplicar el mensaje
    // si el servidor llegó a guardarlo.
    final previous = _pendingSend;
    final pending = previous != null && previous.content == content
        ? previous
        : (id: _newMessageId(), content: content);
    _pendingSend = pending;
    state = state.copyWith(sending: true, error: () => null);
    try {
      final message = await _repository.sendMessage(
        conversationId,
        content,
        messageId: pending.id,
      );
      _pendingSend = null;
      if (ref.mounted) {
        if (!state.messages.any((item) => item.id == message.id)) {
          _receive(message);
        }
        state = state.copyWith(sending: false);
      }
      return true;
    } catch (error) {
      if (ref.mounted) {
        state = state.copyWith(sending: false, error: () => _text(error));
      }
      return false;
    }
  }

  Future<void> toggleReaction(MessageRecord message, String emoji) {
    return _interact(message.id, () async {
      final auth = ref.read(authControllerProvider);
      final userId = auth is AuthAuthenticated ? auth.user.id : '';
      final reactions = await _repository.toggleReaction(message.id, emoji);
      // Solo se aplica la reacción propia: las ajenas llegan por eventos que
      // pueden ser más recientes que esta respuesta.
      final present = reactions[emoji]?.contains(userId) ?? false;
      _update(
        message.id,
        (current) => current.withReaction(emoji, userId, present),
      );
    });
  }

  Future<void> togglePinned(MessageRecord message) {
    final pinned = !message.pinned;
    return _interact(message.id, () async {
      await _repository.setPinned(message.id, pinned);
      _update(message.id, (current) => current.withPinned(pinned));
    });
  }

  Future<void> _interact(
    String messageId,
    Future<void> Function() action,
  ) async {
    if (state.busyMessages.contains(messageId)) {
      return;
    }
    state = state.copyWith(
      busyMessages: {...state.busyMessages, messageId},
      error: () => null,
    );
    String? error;
    try {
      await action();
    } catch (failure) {
      error = _text(failure);
    }
    if (ref.mounted) {
      state = state.copyWith(
        busyMessages: {...state.busyMessages}..remove(messageId),
        error: () => error,
      );
    }
  }

  void _update(
    String messageId,
    MessageRecord Function(MessageRecord current) change,
  ) {
    if (!ref.mounted) {
      return;
    }
    for (final item in [...state.messages, ...state.pinned]) {
      if (item.id == messageId) {
        _receive(change(item));
        return;
      }
    }
  }

  void _receive(MessageRecord message) {
    if (!ref.mounted) {
      return;
    }
    if (_syncing) {
      _liveDuringSync[message.id] = message;
    }
    _apply(message);
  }

  void _apply(MessageRecord message) {
    final messages = [...state.messages];
    final index = messages.indexWhere((item) => item.id == message.id);
    if (index != -1) {
      messages[index] = message;
    } else if (messages.isEmpty ||
        !state.hasOlder ||
        MessageRecord.compare(message, messages.first) > 0) {
      messages
        ..add(message)
        ..sort(MessageRecord.compare);
    }
    // Si es anterior al tramo cargado, aparecerá al paginar.

    final pinned = state.pinned.where((item) => item.id != message.id).toList();
    if (message.pinned) {
      pinned
        ..add(message)
        ..sort((a, b) {
          final first = a.pinnedAt;
          final second = b.pinnedAt;
          return first == null || second == null ? 0 : second.compareTo(first);
        });
    }
    state = state.copyWith(messages: messages, pinned: pinned);
  }

  Future<void> _subscribe() async {
    _cancel();
    try {
      final unsubscribe = await _repository.subscribeMessages(
        conversationId,
        _receive,
      );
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

  static String _text(Object error) =>
      (error is AppError ? error : const UnexpectedError()).userMessage;

  /// Identificador con el formato de PocketBase: 15 caracteres `a-z0-9`.
  static String _newMessageId() {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return [
      for (var i = 0; i < 15; i++) alphabet[random.nextInt(alphabet.length)],
    ].join();
  }
}
