import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import 'auth_card.dart';

/// Cuatro segmentos que se llenan y cambian de color según
/// [AuthValidators.passwordStrength]: débil (error), regular (advertencia),
/// buena (éxito) y fuerte (acento). Siempre acompañados de texto.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final strength = AuthValidators.passwordStrength(password);
    if (strength == PasswordStrength.empty) return const SizedBox.shrink();

    final color = switch (strength) {
      PasswordStrength.weak => scheme.error,
      PasswordStrength.fair => BrandTheme.of(context).warning,
      PasswordStrength.good => scheme.tertiary,
      _ => scheme.secondary,
    };
    final duration = AppMotion.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          for (var i = 1; i <= 4; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: duration,
                curve: AppMotion.curve,
                height: 4,
                decoration: BoxDecoration(
                  color: i <= strength.level ? color : scheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          const SizedBox(width: 6),
          AnimatedDefaultTextStyle(
            duration: duration,
            style: theme.textTheme.labelSmall!.copyWith(color: color),
            child: Text(strength.label.toUpperCase(), key: const ValueKey('password-strength')),
          ),
        ],
      ),
    );
  }
}
