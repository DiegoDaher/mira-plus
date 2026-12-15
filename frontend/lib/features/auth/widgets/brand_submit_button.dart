import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';

/// Botón principal del login y el registro.
///
/// - Incompleto ([ready] = false): superficie apagada. Sigue respondiendo:
///   al tocarlo se validan los campos y se marcan los errores.
/// - Listo: gradiente de marca con brillo.
/// - Enviando: spinner y sin respuesta al toque.
/// - Éxito: se tiñe de verde con ✓ antes de navegar.
class BrandSubmitButton extends StatelessWidget {
  const BrandSubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.ready = false,
    this.loading = false,
    this.success = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool ready;
  final bool loading;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = BrandTheme.of(context);
    final active = ready && !success;
    final foreground = (ready || success) ? scheme.onPrimary : scheme.onSurfaceVariant;
    final enabled = onPressed != null && !loading && !success;

    final Widget content;
    if (success) {
      content = Row(
        key: const ValueKey('success'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_rounded, size: 20, color: scheme.surface),
          const SizedBox(width: 8),
          Text('¡Listo!', style: theme.textTheme.labelLarge?.copyWith(color: scheme.surface)),
        ],
      );
    } else if (loading) {
      content = SizedBox.square(
        key: const ValueKey('loading'),
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
      );
    } else {
      content = Text(
        label,
        key: const ValueKey('label'),
        style: theme.textTheme.labelLarge?.copyWith(color: foreground),
      );
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: success ? 'Listo' : label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.of(context),
        curve: AppMotion.curve,
        height: 52,
        decoration: BoxDecoration(
          color: success ? scheme.tertiary : (active ? null : scheme.surfaceContainerHighest),
          gradient: active ? brand.gradient : null,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: active || success ? Colors.transparent : scheme.outline),
          boxShadow: active
              ? BrandTheme.glow(scheme.primary, alpha: 0.35)
              : success
              ? BrandTheme.glow(scheme.tertiary, alpha: 0.3)
              : const [],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotion.fast),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
