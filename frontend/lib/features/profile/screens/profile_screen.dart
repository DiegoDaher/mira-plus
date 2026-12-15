import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_view.dart';
import '../../auth/view_models/session_view_model.dart';
import '../../auth/widgets/auth_card.dart';
import '../models/user_profile.dart';
import '../view_models/profile_view_model.dart';
import '../widgets/profile_section.dart';

/// GET /users/me + preferences (PUT /users/me/preferences) + password change.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: AsyncView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            onRetry: vm.load,
            builder: (context) => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AccountSection(),
                SizedBox(height: 18),
                _PreferencesSection(),
                SizedBox(height: 18),
                _SecuritySection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}

// --- Account ---------------------------------------------------------------

class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final profile = vm.profile!;
    final user = profile.toAuthUser();
    final theme = Theme.of(context);

    return ProfileSection(
      eyebrow: user.isAdmin ? 'Administrador' : 'Mi cuenta',
      title: 'Perfil',
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: theme.colorScheme.primary,
                child: Text(
                  user.displayName.characters.first.toUpperCase(),
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.displayName, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  Text(profile.email, style: theme.textTheme.bodyMedium),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: vm.savingName ? null : () => _editName(context, vm),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar nombre'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await context.read<SessionViewModel>().logout();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context, ProfileViewModel vm) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: vm.profile!.fullName ?? ''),
    );
    if (name == null || !context.mounted) return;
    final error = await vm.saveName(name);
    if (context.mounted) _toast(context, error ?? 'Nombre actualizado');
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar nombre'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nombre completo'),
          validator: (v) => (v == null || v.trim().length < 2) ? 'Mínimo 2 caracteres' : null,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}

// --- Preferences -----------------------------------------------------------

class _PreferencesSection extends StatelessWidget {
  const _PreferencesSection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final draft = vm.draft;
    final theme = Theme.of(context);

    return ProfileSection(
      eyebrow: 'Preferencias',
      title: 'Personaliza Mira+',
      subtitle: 'Se guardan en tu cuenta y te siguen en cualquier dispositivo.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Géneros favoritos', style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final genre in vm.genres)
                FilterChip(
                  label: Text(genre.name),
                  selected: draft.favoriteGenres.contains(genre),
                  onSelected: (_) => vm.toggleGenre(genre),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 18,
            runSpacing: 18,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 300,
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('classification-${draft.preferredClassification}'),
                  initialValue: draft.preferredClassification,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Clasificación preferida'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Sin preferencia')),
                    for (final entry in profileClassifications.entries)
                      DropdownMenuItem<String?>(value: entry.key, child: Text(entry.value)),
                  ],
                  onChanged: vm.setClassification,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Idioma', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: [
                      for (final entry in profileLanguages.entries)
                        ButtonSegment(value: entry.key, label: Text(entry.value)),
                    ],
                    selected: {draft.preferredLanguage},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => vm.setLanguage(s.first),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Avisarme de próximos estrenos'),
            value: draft.notifyReleases,
            onChanged: vm.setNotifyReleases,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Avisarme de eventos (festivales, premieres, maratones)'),
            value: draft.notifyEvents,
            onChanged: vm.setNotifyEvents,
          ),
          if (vm.preferencesError != null) ...[
            const SizedBox(height: 10),
            AuthErrorBanner(vm.preferencesError!),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            children: [
              FilledButton.icon(
                onPressed: vm.hasUnsavedChanges && !vm.savingPreferences
                    ? () async {
                        final ok = await vm.savePreferences();
                        if (ok && context.mounted) _toast(context, 'Preferencias guardadas');
                      }
                    : null,
                icon: vm.savingPreferences
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: const Text('Guardar preferencias'),
              ),
              if (vm.hasUnsavedChanges)
                TextButton(onPressed: vm.discardChanges, child: const Text('Descartar cambios')),
            ],
          ),
        ],
      ),
    );
  }
}

// --- Security --------------------------------------------------------------

class _SecuritySection extends StatefulWidget {
  const _SecuritySection();

  @override
  State<_SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState extends State<_SecuritySection> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit(ProfileViewModel vm) async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await vm.changePassword(
      currentPassword: _current.text,
      password: _password.text,
      passwordConfirmation: _confirmation.text,
    );
    if (!ok || !mounted) return;
    _formKey.currentState!.reset();
    _current.clear();
    _password.clear();
    _confirmation.clear();
    _toast(context, 'Contraseña actualizada. Cerramos tus otras sesiones.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final errors = vm.passwordFieldErrors;
    return ProfileSection(
      eyebrow: 'Seguridad',
      title: 'Cambiar contraseña',
      subtitle: 'Al cambiarla se cierran tus sesiones en otros dispositivos.',
      child: Form(
        key: _formKey,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (vm.passwordError != null) AuthErrorBanner(vm.passwordError!),
              TextFormField(
                controller: _current,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Contraseña actual',
                  errorText: errors['currentPassword'],
                ),
                validator: (v) => AuthValidators.required(v, 'Escribe tu contraseña actual'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'Nueva contraseña',
                  helperText: 'Mínimo 8 caracteres',
                  errorText: errors['password'],
                ),
                validator: AuthValidators.newPassword,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmation,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirma la nueva contraseña'),
                validator: (v) => v != _password.text ? 'Las contraseñas no coinciden' : null,
                onFieldSubmitted: (_) => _submit(vm),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: vm.changingPassword ? null : () => _submit(vm),
                  icon: const Icon(Icons.lock_reset, size: 18),
                  label: const Text('Actualizar contraseña'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
