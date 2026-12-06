import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../view_models/session_view_model.dart';
import '../widgets/auth_card.dart';

/// POST /auth/register. Logs the user in on success.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.from});

  final String? from;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<SessionViewModel>().register(
          fullName: _name.text,
          email: _email.text,
          password: _password.text,
          passwordConfirmation: _confirmation.text,
        );
    if (ok && mounted) context.go(widget.from ?? '/perfil');
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final errors = session.fieldErrors;
    return Form(
      key: _formKey,
      child: AuthCard(
        eyebrow: 'Nueva cuenta',
        title: 'Crea tu cuenta',
        subtitle: 'Solo te pedimos lo necesario para guardar tus preferencias.',
        children: [
          if (session.errorMessage != null && errors.isEmpty) AuthErrorBanner(session.errorMessage!),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: 'Nombre completo',
              prefixIcon: const Icon(Icons.badge_outlined),
              errorText: errors['fullName'],
            ),
            validator: (v) => AuthValidators.required(v, 'Escribe tu nombre'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: 'Correo',
              prefixIcon: const Icon(Icons.mail_outline),
              errorText: errors['email'],
            ),
            validator: AuthValidators.email,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Contraseña',
              helperText: 'Mínimo 8 caracteres',
              prefixIcon: const Icon(Icons.lock_outline),
              errorText: errors['password'],
            ),
            validator: AuthValidators.newPassword,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmation,
            obscureText: true,
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Confirma la contraseña',
              prefixIcon: Icon(Icons.lock_outline),
            ),
            validator: (v) => v != _password.text ? 'Las contraseñas no coinciden' : null,
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: session.submitting ? null : _submit,
            child: session.submitting
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Crear cuenta'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              session.resetForm();
              context.go(Uri(
                path: '/login',
                queryParameters: widget.from == null ? null : {'from': widget.from},
              ).toString());
            },
            child: const Text('¿Ya tienes cuenta? Inicia sesión'),
          ),
        ],
      ),
    );
  }
}
