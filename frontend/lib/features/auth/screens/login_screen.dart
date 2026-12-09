import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/utils/date_format.dart';
import '../view_models/session_view_model.dart';
import '../widgets/auth_card.dart';
import '../widgets/auth_field.dart';
import '../widgets/brand_submit_button.dart';

/// POST /auth/login. [from] is where to go after a successful login.
///
/// Formulario interactivo: cada campo cambia de color según su estado
/// ([AuthField]), el botón toma el gradiente de marca cuando el formulario
/// está completo y se pone verde al entrar. «Recordarme» decide si el token
/// dura 30 días y se guarda en el dispositivo, o 1 día solo en memoria.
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
  late final _fields = Listenable.merge([_email, _password]);
  bool _remember = true;
  int _shakes = 0;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _ready => AuthValidators.email(_email.text) == null && _password.text.isNotEmpty;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final session = context.read<SessionViewModel>();
    // Captured before the request: when the session becomes authenticated the
    // router's guard leaves /login and this screen may already be unmounted.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await session.login(
      email: _email.text,
      password: _password.text,
      remember: _remember,
      successDelay: AppMotion.of(context, AppMotion.slow),
    );
    if (!ok) {
      if (mounted) setState(() => _shakes++);
      return;
    }
    _greet(messenger, session);
    if (mounted) context.go(widget.from ?? '/perfil');
  }

  void _greet(ScaffoldMessengerState? messenger, SessionViewModel session) {
    final name = session.user?.displayName;
    final previous = session.previousLoginAt;
    if (messenger == null || name == null) return;
    final when = previous == null
        ? 'Es tu primer acceso.'
        : 'Último acceso: ${DateFormatEs.long(previous)}, ${DateFormatEs.time(previous)}.';
    messenger.showSnackBar(SnackBar(content: Text('¡Hola de nuevo, $name! $when')));
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final errors = session.fieldErrors;
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: AuthCard(
        eyebrow: 'Tu cuenta',
        title: 'Inicia sesión',
        subtitle: 'Guarda favoritos, reserva funciones y personaliza tu cartelera.',
        busy: session.submitting,
        shakeTrigger: _shakes,
        children: [
          AuthErrorBanner(errors.isEmpty ? session.errorMessage : null),
          AuthField(
            key: const ValueKey('login-email'),
            controller: _email,
            label: 'Correo',
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            serverError: errors['email'],
            validator: AuthValidators.email,
          ),
          const SizedBox(height: 14),
          AuthField(
            key: const ValueKey('login-password'),
            controller: _password,
            label: 'Contraseña',
            icon: Icons.lock_outline,
            obscurable: true,
            detectCapsLock: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submit(),
            serverError: errors['password'],
            validator: (v) => AuthValidators.required(v, 'Escribe tu contraseña'),
          ),
          const SizedBox(height: 8),
          InkWell(
            key: const ValueKey('login-remember'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _remember = !_remember),
            child: Row(
              children: [
                Checkbox(
                  value: _remember,
                  onChanged: (v) => setState(() => _remember = v ?? true),
                  activeColor: theme.colorScheme.primary,
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Recordarme',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                      children: [
                        TextSpan(
                          text: _remember
                              ? '  ·  30 días en este dispositivo'
                              : '  ·  solo esta sesión',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: _fields,
            builder: (context, _) => BrandSubmitButton(
              key: const ValueKey('auth-submit'),
              label: 'Entrar',
              ready: _ready,
              loading: session.submitting,
              success: session.succeeded,
              onPressed: _submit,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              session.resetForm();
              context.go(
                Uri(path: '/registro', queryParameters: _fromQuery(widget.from)).toString(),
              );
            },
            child: const Text('¿No tienes cuenta? Regístrate'),
          ),
        ],
      ),
    );
  }
}

Map<String, String>? _fromQuery(String? from) => from == null ? null : {'from': from};
