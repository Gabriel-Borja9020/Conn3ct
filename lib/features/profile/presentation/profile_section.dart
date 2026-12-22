import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../design/seraph_design.dart';
import '../../auth/domain/auth_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/avatar_picker.dart';

/// Perfil propio: foto, datos visibles y edición.
class ProfileSection extends ConsumerStatefulWidget {
  const ProfileSection({super.key});

  @override
  ConsumerState<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends ConsumerState<ProfileSection> {
  bool _uploading = false;
  String? _notice;
  String? _error;

  Future<void> _editProfile(AuthUser user) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );
    if (saved == true && mounted) {
      setState(() {
        _notice = 'Perfil actualizado.';
        _error = null;
      });
    }
  }

  Future<void> _changeAvatar() async {
    if (_uploading) {
      return;
    }
    setState(() {
      _uploading = true;
      _notice = null;
      _error = null;
    });
    String? notice;
    String? error;
    try {
      final image = await ref.read(avatarPickerProvider)();
      if (image != null) {
        await ref.read(authControllerProvider.notifier).updateAvatar(image);
        notice = 'Foto de perfil actualizada.';
      }
    } on AppError catch (failure) {
      error = failure.userMessage;
    } catch (_) {
      error = 'No se pudo abrir la imagen. Prueba con otra.';
    }
    if (mounted) {
      setState(() {
        _uploading = false;
        _notice = notice;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;
    final message = _error ?? _notice;
    final color = _error == null
        ? theme.colorScheme.primary
        : theme.colorScheme.error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mi perfil', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (user != null)
          _ProfileCard(
            user: user,
            uploading: _uploading,
            onChangeAvatar: _changeAvatar,
            onEdit: () => _editProfile(user),
          )
        else
          Text(
            'Inicia sesión para ver y editar tu perfil.',
            style: theme.textTheme.bodyMedium,
          ),
        if (message != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                _error == null
                    ? Icons.check_circle_outline
                    : Icons.error_outline,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.uploading,
    required this.onChangeAvatar,
    required this.onEdit,
  });

  final AuthUser user;
  final bool uploading;
  final VoidCallback onChangeAvatar;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bio = user.bio.trim();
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
          Column(
            children: [
              UserAvatar(
                name: user.displayName,
                imageUrl: user.avatarUrl,
                radius: 32,
              ),
              const SizedBox(height: 4),
              uploading
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      key: const ValueKey('change-avatar-button'),
                      tooltip: 'Cambiar foto de perfil',
                      onPressed: onChangeAvatar,
                      icon: const Icon(Icons.photo_camera_outlined),
                    ),
            ],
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
