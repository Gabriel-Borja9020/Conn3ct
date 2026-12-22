import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../design/seraph_design.dart';
import '../../conversations/data/conversation_repository.dart';
import '../domain/public_user.dart';
import 'user_search_controller.dart';

/// Resultados de la búsqueda de usuarios por identificador público.
///
/// Solo muestra la proyección pública que entrega el servidor (nombre visible,
/// identificador público y biografía); nunca correo ni datos de autenticación.
class UserSearchPanel extends ConsumerWidget {
  const UserSearchPanel({super.key, this.onConversationStarted});

  /// Se invoca cuando el perfil abre una conversación tras enviar la solicitud.
  final ValueChanged<ConversationRecord>? onConversationStarted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userSearchControllerProvider);
    final controller = ref.read(userSearchControllerProvider.notifier);

    switch (state.phase) {
      case UserSearchPhase.idle:
        return const SizedBox.shrink();
      case UserSearchPhase.loading:
        return const _SearchMessage(
          leading: CircularProgressIndicator(),
          title: 'Buscando usuarios…',
          message: 'Consultando perfiles públicos en el servidor.',
        );
      case UserSearchPhase.failure:
        return _SearchMessage(
          icon: Icons.error_outline,
          title: 'No se pudo completar la búsqueda',
          message: state.errorMessage ?? const UnexpectedError().userMessage,
          action: state.retryable
              ? OutlinedButton.icon(
                  onPressed: controller.retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                )
              : null,
        );
      case UserSearchPhase.success:
        if (state.items.isEmpty) {
          return const _SearchMessage(
            icon: Icons.search_off,
            title: 'No se encontraron usuarios',
            message:
                'No hay perfiles visibles que coincidan con ese identificador.',
          );
        }
        return _ResultsList(
          state: state,
          onLoadMore: controller.loadMore,
          onConversationStarted: onConversationStarted,
        );
    }
  }
}

class _SearchMessage extends StatelessWidget {
  const _SearchMessage({
    required this.title,
    required this.message,
    this.icon,
    this.leading,
    this.action,
  });

  final String title;
  final String message;
  final IconData? icon;
  final Widget? leading;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ?leading,
            if (icon != null)
              Icon(icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({
    required this.state,
    required this.onLoadMore,
    required this.onConversationStarted,
  });

  final UserSearchState state;
  final Future<void> Function() onLoadMore;
  final ValueChanged<ConversationRecord>? onConversationStarted;

  @override
  Widget build(BuildContext context) {
    final hasFooter =
        state.hasMore || state.loadingMore || state.loadMoreError != null;
    final itemCount = state.items.length + (hasFooter ? 1 : 0);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (index < state.items.length) {
              final user = state.items[index];
              return _UserResultCard(
                user: user,
                onConversationStarted: onConversationStarted,
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: _SearchFooter(state: state, onLoadMore: onLoadMore),
            );
          },
        ),
      ),
    );
  }
}

class _UserResultCard extends StatelessWidget {
  const _UserResultCard({
    required this.user,
    required this.onConversationStarted,
  });

  final PublicUser user;
  final ValueChanged<ConversationRecord>? onConversationStarted;

  Future<void> _openProfile(BuildContext context) async {
    final conversation = await showDialog<ConversationRecord>(
      context: context,
      builder: (context) => _PublicProfileDialog(user: user),
    );
    if (conversation != null) {
      onConversationStarted?.call(conversation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bio = user.bio.trim();
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: () => _openProfile(context),
        leading: CircleAvatar(
          backgroundColor: SeraphDesign.paper,
          foregroundColor: SeraphDesign.ocean,
          child: Text(user.initial),
        ),
        title: Text(user.displayName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '@${user.publicId}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (bio.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(bio, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _PublicProfileDialog extends ConsumerStatefulWidget {
  const _PublicProfileDialog({required this.user});

  final PublicUser user;

  @override
  ConsumerState<_PublicProfileDialog> createState() =>
      _PublicProfileDialogState();
}

class _PublicProfileDialogState extends ConsumerState<_PublicProfileDialog> {
  bool _sending = false;
  String? _error;

  Future<void> _sendRequest() async {
    if (_sending) {
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final conversation = await ref
          .read(conversationRepositoryProvider)
          .requestConversation(widget.user.id);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(conversation);
    } on AppError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        _error = error.userMessage;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        _error = const UnexpectedError().userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = widget.user;
    final bio = user.bio.trim();
    return AlertDialog(
      title: const Text('Perfil público'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: SeraphDesign.paper,
                foregroundColor: SeraphDesign.ocean,
                child: Text(user.initial, style: theme.textTheme.headlineSmall),
              ),
              const SizedBox(height: 14),
              Text(
                user.displayName,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '@${user.publicId}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                bio.isEmpty ? 'Sin biografía.' : bio,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
        FilledButton(
          key: const ValueKey('send-request-button'),
          onPressed: _sending ? null : _sendRequest,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_sending) ...[
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
              ],
              const Text('Enviar solicitud'),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchFooter extends StatelessWidget {
  const _SearchFooter({required this.state, required this.onLoadMore});

  final UserSearchState state;
  final Future<void> Function() onLoadMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (state.loadingMore) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 8),
            Text('Cargando más resultados…'),
          ],
        ),
      );
    }

    if (state.loadMoreError != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            state.loadMoreError!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onLoadMore,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar carga'),
          ),
        ],
      );
    }

    return Center(
      child: OutlinedButton.icon(
        onPressed: onLoadMore,
        icon: const Icon(Icons.expand_more),
        label: const Text('Cargar más'),
      ),
    );
  }
}
