import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/widgets/auth_message.dart';

class RegistrationPage extends ConsumerStatefulWidget {
  const RegistrationPage({super.key});

  @override
  ConsumerState<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends ConsumerState<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _publicIdController = TextEditingController();
  final _invitationCodeController = TextEditingController();
  final _invitationCodeFocus = FocusNode();

  bool _showPassword = false;
  bool _showConfirmation = false;
  bool _useInvitationCode = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _displayNameController.dispose();
    _publicIdController.dispose();
    _invitationCodeController.dispose();
    _invitationCodeFocus.dispose();
    super.dispose();
  }

  void _toggleInvitationCode() {
    if (_submitting) {
      return;
    }
    setState(() {
      _useInvitationCode = !_useInvitationCode;
      _error = null;
      if (!_useInvitationCode) {
        _invitationCodeController.clear();
      }
    });
    if (_useInvitationCode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _invitationCodeFocus.requestFocus();
        }
      });
    }
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }

    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .register(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            displayName: _displayNameController.text.trim(),
            publicId: _publicIdController.text.trim().toLowerCase(),
            invitationCode: _useInvitationCode
                ? _invitationCodeController.text.trim()
                : null,
          );
      TextInput.finishAutofillContext();
      if (mounted) {
        context.go('/conversaciones');
      }
    } on AppError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = error.userMessage);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _error = const UnexpectedError().userMessage);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: _submitting ? null : () => context.go('/'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Seraph Conn3ct'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Image.asset(
                              'assets/branding/seraph_conn3ct.png',
                              width: 154,
                              fit: BoxFit.contain,
                              semanticLabel: 'Seraph Conn3ct',
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Crear cuenta',
                            style: theme.textTheme.headlineMedium,
                            textAlign: TextAlign.start,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Introduce tus datos para registrarte.',
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.start,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 20),
                            AuthMessage(message: _error!),
                          ],
                          const SizedBox(height: 24),
                          if (_useInvitationCode) ...[
                            TextFormField(
                              key: const ValueKey('invitation-code-field'),
                              controller: _invitationCodeController,
                              focusNode: _invitationCodeFocus,
                              enabled: !_submitting,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(9),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Código de invitación',
                                helperText: 'Código de 9 dígitos que te compartió quien te invitó',
                                prefixIcon: Icon(
                                  Icons.confirmation_number_outlined,
                                ),
                              ),
                              validator: (value) {
                                final code = (value ?? '').replaceAll(
                                  RegExp(r'\s+'),
                                  '',
                                );
                                if (code.isEmpty) {
                                  return 'Escribe el código de invitación.';
                                }
                                if (!RegExp(r'^[0-9]{9}$').hasMatch(code)) {
                                  return 'El código debe tener 9 dígitos.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          TextFormField(
                            controller: _emailController,
                            enabled: !_submitting,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'Correo electrónico',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator: (value) {
                              final email = value?.trim() ?? '';
                              if (email.isEmpty) {
                                return 'Escribe tu correo.';
                              }
                              if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(email)) {
                                return 'Escribe un correo electrónico válido.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            enabled: !_submitting,
                            obscureText: !_showPassword,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              helperText: 'Mínimo 8 caracteres',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _showPassword
                                    ? 'Ocultar contraseña'
                                    : 'Mostrar contraseña',
                                onPressed: _submitting
                                    ? null
                                    : () => setState(
                                        () => _showPassword = !_showPassword,
                                      ),
                                icon: Icon(
                                  _showPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                              ),
                            ),
                            validator: (value) {
                              final password = value ?? '';
                              if (password.isEmpty) {
                                return 'Escribe una contraseña.';
                              }
                              if (password.length < 8) {
                                return 'La contraseña debe tener al menos 8 caracteres.';
                              }
                              if (password.length > 128) {
                                return 'La contraseña admite hasta 128 caracteres.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _confirmController,
                            enabled: !_submitting,
                            obscureText: !_showConfirmation,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: InputDecoration(
                              labelText: 'Confirmar contraseña',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _showConfirmation
                                    ? 'Ocultar confirmación'
                                    : 'Mostrar confirmación',
                                onPressed: _submitting
                                    ? null
                                    : () => setState(
                                        () => _showConfirmation =
                                            !_showConfirmation,
                                      ),
                                icon: Icon(
                                  _showConfirmation
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                              ),
                            ),
                            validator: (value) =>
                                value != _passwordController.text
                                ? 'Las contraseñas no coinciden.'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _displayNameController,
                            enabled: !_submitting,
                            textInputAction: TextInputAction.next,
                            maxLength: 40,
                            decoration: const InputDecoration(
                              labelText: 'Nombre visible',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            validator: (value) {
                              final name = value?.trim() ?? '';
                              if (name.isEmpty) {
                                return 'Escribe un nombre visible.';
                              }
                              if (name.length > 40) {
                                return 'El nombre visible admite hasta 40 caracteres.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _publicIdController,
                            enabled: !_submitting,
                            textInputAction: TextInputAction.done,
                            autocorrect: false,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp('[a-z0-9_]'),
                              ),
                              LengthLimitingTextInputFormatter(20),
                            ],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                              labelText: 'Identificador público',
                              helperText: '3 a 20 caracteres: letras minúsculas, números o guion bajo',
                              prefixIcon: Icon(Icons.alternate_email),
                            ),
                            validator: (value) {
                              final publicId = value?.trim() ?? '';
                              if (!RegExp(r'^[a-z0-9_]{3,20}$')
                                  .hasMatch(publicId)) {
                                return 'Usa entre 3 y 20 caracteres: letras '
                                    'minúsculas, números o guion bajo.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _submitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: _submitting
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Crear cuenta'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _submitting
                                ? null
                                : () => context.go('/iniciar-sesion'),
                            child: const Text('Ya tengo una cuenta'),
                          ),
                          const SizedBox(height: 4),
                          OutlinedButton.icon(
                            key: const ValueKey('invitation-code-button'),
                            onPressed: _submitting
                                ? null
                                : _toggleInvitationCode,
                            icon: Icon(
                              _useInvitationCode
                                  ? Icons.close
                                  : Icons.confirmation_number_outlined,
                            ),
                            label: Text(
                              _useInvitationCode
                                  ? 'Quitar código'
                                  : 'Tengo un código',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
