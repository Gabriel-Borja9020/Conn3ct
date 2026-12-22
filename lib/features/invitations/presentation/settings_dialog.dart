import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../design/seraph_design.dart';
import '../../auth/domain/auth_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/invitation_repository_provider.dart';
import '../domain/issued_invitation.dart';

/// Diálogo de configuración con la emisión de invitaciones personales.
///
/// El código de 9 dígitos lo genera el servidor central (PocketBase), se
/// muestra una sola vez y se comparte mediante el portapapeles. La aplicación
/// no guarda ni registra el código en logs.
class SettingsDialog extends ConsumerStatefulWidget {
  const SettingsDialog({super.key});

  @override
  ConsumerState<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<SettingsDialog> {
  IssuedInvitation? _invitation;
  bool _creating = false;
  bool _copied = false;
  bool _profileSaved = false;
  String? _error;

  Future<void> _editProfile(AuthUser user) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );
    if (saved == true && mounted) {
      setState(() {
        _profileSaved = true;
        _error = null;
      });
    }
  }

  Future<void> _createInvitation() async {
    if (_creating) {
      return;
    }

    setState(() {
      _creating = true;
      _error = null;
      _copied = false;
    });

    try {
      final invitation = await ref
          .read(invitationRepositoryProvider)
          .createInvitation();
      if (!mounted) {
        return;
      }
      setState(() {
        _invitation = invitation;
        _creating = false;
      });
    } on AppError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _creating = false;
        _error = error.userMessage;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _creating = false;
        _error = const UnexpectedError().userMessage;
      });
    }
  }

  Future<void> _copyInvitation() async {
    final invitation = _invitation;
    if (invitation == null) {
      return;
    }

    final message =
        'Te invito a Seraph Conn3ct. Instala la aplicación desde Android o '
        'Windows. Código de invitación: ${invitation.code} '
        '(válido durante 24 horas).';
    try {
      await Clipboard.setData(ClipboardData(text: message));
      if (!mounted) {
        return;
      }
      setState(() {
        _copied = true;
        _error = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _copied = false;
        _error = 'No se pudo copiar la invitación. Selecciona el código manualmente.';
      });
    }
  }

  String _formatExpiry(DateTime value) {
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} '
        'a las ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final invitation = _invitation;
    final authState = ref.watch(authControllerProvider);
    final currentUser = authState is AuthAuthenticated ? authState.user : null;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.settings_outlined),
          SizedBox(width: 12),
          Expanded(child: Text('Configuración')),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Mi perfil', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              if (currentUser != null)
                _ProfileCard(
                  user: currentUser,
                  onEdit: () => _editProfile(currentUser),
                )
              else
                Text(
                  'Inicia sesión para ver y editar tu perfil.',
                  style: theme.textTheme.bodyMedium,
                ),
              if (_profileSaved) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Perfil actualizado.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 18),
              Text('Invitar a una persona', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                'Genera un código aleatorio de 9 dígitos válido durante 24 '
                'horas y compártelo con la persona que quieras invitar a '
                'Seraph Conn3ct.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              if (invitation != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: SeraphDesign.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SeraphDesign.line),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Código de invitación',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: SeraphDesign.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        label: 'Código de invitación de 9 dígitos',
                        child: SelectableText(
                          invitation.code,
                          key: const ValueKey('invitation-code'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: SeraphDesign.ink,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Válida hasta el ${_formatExpiry(invitation.expiresAt)} '
                        '(24 horas).',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                if (_copied) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Invitación copiada al portapapeles.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const ValueKey('copy-invitation-button'),
                  onPressed: _creating ? null : _copyInvitation,
                  icon: const Icon(Icons.copy),
                  label: const Text('Copiar invitación'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('create-another-invitation-button'),
                  onPressed: _creating ? null : _createInvitation,
                  icon: _creating
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                  label: Text(
                    _creating
                        ? 'Generando invitación…'
                        : 'Generar otra invitación',
                  ),
                ),
              ] else
                FilledButton.icon(
                  key: const ValueKey('create-invitation-button'),
                  onPressed: _creating ? null : _createInvitation,
                  icon: _creating
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.card_giftcard_outlined),
                  label: Text(
                    _creating ? 'Generando invitación…' : 'Generar invitación',
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                _SettingsError(message: _error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user, required this.onEdit});

  final AuthUser user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bio = user.bio.trim();
    final trimmedName = user.displayName.trim();
    final initial = trimmedName.isEmpty
        ? '?'
        : String.fromCharCode(trimmedName.runes.first).toUpperCase();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SeraphDesign.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SeraphDesign.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            foregroundColor: SeraphDesign.ocean,
            child: Text(initial),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.displayName, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '@${user.publicId}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(user.email, style: theme.textTheme.bodySmall),
                const SizedBox(height: 6),
                Text(
                  bio.isEmpty ? 'Sin biografía.' : bio,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('edit-profile-button'),
            tooltip: 'Editar perfil',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }
}

class _EditProfileDialog extends ConsumerStatefulWidget {
  const _EditProfileDialog({required this.user});

  final AuthUser user;

  @override
  ConsumerState<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _displayNameController;
  late final TextEditingController _bioController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _displayNameController = TextEditingController(
      text: widget.user.displayName,
    );
    _bioController = TextEditingController(text: widget.user.bio);
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            displayName: _displayNameController.text.trim(),
            bio: _bioController.text.trim(),
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on AppError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = error.userMessage;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = const UnexpectedError().userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = widget.user;
    return AlertDialog(
      title: const Text('Editar perfil'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Identificador público: @${user.publicId}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'Correo: ${user.email}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'El identificador público y el correo no se pueden cambiar '
                  'desde aquí.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('profile-display-name'),
                  controller: _displayNameController,
                  enabled: !_saving,
                  maxLength: 40,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nombre visible',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty || trimmed.length > 40) {
                      return 'El nombre visible debe tener entre 1 y 40 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const ValueKey('profile-bio'),
                  controller: _bioController,
                  enabled: !_saving,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'Biografía',
                    helperText: 'Entre 4 y 160 caracteres o déjala vacía.',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isNotEmpty &&
                        (trimmed.length < 4 || trimmed.length > 160)) {
                      return 'La biografía debe tener entre 4 y 160 caracteres o quedar vacía.';
                    }
                    return null;
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('save-profile-button'),
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar cambios'),
        ),
      ],
    );
  }
}

class _SettingsError extends StatelessWidget {
  const _SettingsError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
