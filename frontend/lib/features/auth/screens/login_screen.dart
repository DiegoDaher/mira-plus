import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../view_models/session_view_model.dart';
import '../widgets/auth_card.dart';

/// POST /auth/login. [from] is where to go after a successful login.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.from});

  final String? from;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final session = context.read<SessionViewModel>();
    final ok = await session.login(email: _email.text, password: _password.text);
    if (ok && mounted) context.go(widget.from ?? '/perfil');
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    return Form(
      key: _formKey,
      child: AuthCard(
        eyebrow: 'Tu cuenta',
        title: 'Inicia sesión',
        subtitle: 'Guarda favoritos, reserva funciones y personaliza tu cartelera.',
        children: [
          if (session.errorMessage != null && session.fieldErrors.isEmpty)
            AuthErrorBanner(session.errorMessage!),
          TextFormField(
            key: const ValueKey('login-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: 'Correo',
              prefixIcon: const Icon(Icons.mail_outline),
              errorText: session.fieldErrors['email'],
            ),
            validator: AuthValidators.email,
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const ValueKey('login-password'),
            controller: _password,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Contraseña',
              prefixIcon: const Icon(Icons.lock_outline),
              errorText: session.fieldErrors['password'],
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Mostrar' : 'Ocultar',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              ),
            ),
            validator: (v) => AuthValidators.required(v, 'Escribe tu contraseña'),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: session.submitting ? null : _submit,
            child: session.submitting
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Entrar'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              session.resetForm();
              context.go(Uri(path: '/registro', queryParameters: _fromQuery(widget.from)).toString());
            },
            child: const Text('¿No tienes cuenta? Regístrate'),
          ),
        ],
      ),
    );
  }
}

Map<String, String>? _fromQuery(String? from) => from == null ? null : {'from': from};
