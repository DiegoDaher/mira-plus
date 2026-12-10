import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/mono_label.dart';
import '../../../core/widgets/shake.dart';

/// Centered card shared by the login and register screens: logo, a brand
/// gradient bar on top (animated while [busy]) and a shake on [shakeTrigger].
class AuthCard extends StatelessWidget {
  const AuthCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.children,
    this.busy = false,
    this.shakeTrigger = 0,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool busy;
  final int shakeTrigger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Shake(
            trigger: shakeTrigger,
            distance: 8,
            child: Material(
              color: theme.colorScheme.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                side: BorderSide(color: theme.colorScheme.outline),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BrandBar(busy: busy),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(alignment: Alignment.centerLeft, child: BrandLogo(height: 26)),
                        const SizedBox(height: 22),
                        MonoLabel(eyebrow),
                        const SizedBox(height: 8),
                        Text(title, style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 6),
                        Text(subtitle, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 24),
                        ...children,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Línea de 3 px con el gradiente de marca. Mientras [busy], el gradiente
/// avanza en bucle (indicador de progreso de marca).
class BrandBar extends StatefulWidget {
  const BrandBar({super.key, this.busy = false});

  final bool busy;

  @override
  State<BrandBar> createState() => _BrandBarState();
}

class _BrandBarState extends State<BrandBar> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BrandBar old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.busy && !AppMotion.reduced(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = BrandTheme.of(context).gradient.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        height: 3,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [...colors, colors.first],
            tileMode: TileMode.repeated,
            transform: _Slide(_controller.value),
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.t);

  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * t, 0, 0);
}

/// Error banner with the API's message. Enters with a fade and a size change.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner(this.message, {super.key});

  /// Null hides the banner (animated).
  final String? message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.of(context);
    final text = message;
    return AnimatedSize(
      duration: duration,
      curve: AppMotion.curve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration,
        child: text == null
            ? const SizedBox(width: double.infinity)
            : Container(
                key: ValueKey(text),
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: scheme.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: scheme.error.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, size: 18, color: scheme.error),
                    const SizedBox(width: 10),
                    Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Fuerza de una contraseña nueva (medidor del registro).
enum PasswordStrength {
  empty(0, ''),
  weak(1, 'Débil'),
  fair(2, 'Regular'),
  good(3, 'Buena'),
  strong(4, 'Fuerte');

  const PasswordStrength(this.level, this.label);

  final int level;
  final String label;
}

/// Simple client-side checks; the API validates again.
abstract final class AuthValidators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Escribe tu correo';
    if (!_email.hasMatch(v)) return 'Correo no válido';
    return null;
  }

  static String? required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  static String? newPassword(String? value) {
    if (value == null || value.length < 8) return 'Mínimo 8 caracteres';
    return null;
  }

  /// Un punto por: 8+ caracteres, 12+ caracteres, mayúsculas y minúsculas,
  /// un número y un símbolo. Menos de 8 caracteres siempre es «débil».
  static PasswordStrength passwordStrength(String value) {
    if (value.isEmpty) return PasswordStrength.empty;
    if (value.length < 8) return PasswordStrength.weak;
    var score = 1;
    if (value.length >= 12) score++;
    if (RegExp('[a-z]').hasMatch(value) && RegExp('[A-Z]').hasMatch(value)) score++;
    if (RegExp(r'\d').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) score++;
    return switch (score) {
      1 => PasswordStrength.weak,
      2 => PasswordStrength.fair,
      3 => PasswordStrength.good,
      _ => PasswordStrength.strong,
    };
  }
}
