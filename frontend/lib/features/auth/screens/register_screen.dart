import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_motion.dart';
import '../view_models/session_view_model.dart';
import '../widgets/auth_card.dart';
import '../widgets/auth_field.dart';
import '../widgets/brand_submit_button.dart';
import '../widgets/password_strength_meter.dart';

/// POST /auth/register. Logs the user in on success.
/// Usa los mismos campos interactivos que el login, más el medidor de fuerza.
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
  late final _fields = Listenable.merge([_name, _email, _password, _confirmation]);
  int _shakes = 0;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  String? _matches(String? v) => v != _password.text ? 'Las contraseñas no coinciden' : null;

  bool get _ready =>
      AuthValidators.required(_name.text, '') == null &&
      AuthValidators.email(_email.text) == null &&
      AuthValidators.newPassword(_password.text) == null &&
      _confirmation.text.isNotEmpty &&
      _matches(_confirmation.text) == null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<SessionViewModel>().register(
      fullName: _name.text,
      email: _email.text,
      password: _password.text,
      passwordConfirmation: _confirmation.text,
      successDelay: AppMotion.of(context, AppMotion.slow),
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _shakes++);
      return;
    }
    context.go(widget.from ?? '/perfil');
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
        busy: session.submitting,
        shakeTrigger: _shakes,
        children: [
          AuthErrorBanner(errors.isEmpty ? session.errorMessage : null),
          AuthField(
            key: const ValueKey('register-name'),
            controller: _name,
            label: 'Nombre completo',
            icon: Icons.badge_outlined,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            serverError: errors['fullName'],
            validator: (v) => AuthValidators.required(v, 'Escribe tu nombre'),
          ),
          const SizedBox(height: 14),
          AuthField(
            key: const ValueKey('register-email'),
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
            key: const ValueKey('register-password'),
            controller: _password,
            label: 'Contraseña',
            icon: Icons.lock_outline,
            helperText: 'Mínimo 8 caracteres',
            obscurable: true,
            detectCapsLock: true,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            serverError: errors['password'],
            validator: AuthValidators.newPassword,
          ),
          ListenableBuilder(
            listenable: _password,
            builder: (context, _) => PasswordStrengthMeter(password: _password.text),
          ),
          const SizedBox(height: 14),
          AuthField(
            key: const ValueKey('register-confirmation'),
            controller: _confirmation,
            label: 'Confirma la contraseña',
            icon: Icons.lock_reset_outlined,
            obscurable: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            extraValidationListenable: _password,
            validator: (v) => AuthValidators.required(v, 'Confirma tu contraseña') ?? _matches(v),
          ),
          const SizedBox(height: 22),
          ListenableBuilder(
            listenable: _fields,
            builder: (context, _) => BrandSubmitButton(
              key: const ValueKey('auth-submit'),
              label: 'Crear cuenta',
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
                Uri(
                  path: '/login',
                  queryParameters: widget.from == null ? null : {'from': widget.from},
                ).toString(),
              );
            },
            child: const Text('¿Ya tienes cuenta? Inicia sesión'),
          ),
        ],
      ),
    );
  }
}
