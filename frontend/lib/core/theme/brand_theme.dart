import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Piezas de marca que no caben en `ColorScheme`: advertencia y gradiente.
/// Se lee con `BrandTheme.of(context)`.
@immutable
class BrandTheme extends ThemeExtension<BrandTheme> {
  const BrandTheme({required this.warning, required this.gradient});

  /// Ámbar para estados intermedios (Bloq Mayús, contraseña «regular»).
  final Color warning;

  /// Gradiente de marca: primario → acento, en diagonal.
  final LinearGradient gradient;

  static const mira = BrandTheme(
    warning: AppColors.warning,
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.primary, AppColors.accent],
    ),
  );

  static BrandTheme of(BuildContext context) => Theme.of(context).extension<BrandTheme>() ?? mira;

  /// Brillo suave alrededor de un campo o botón en el color del estado.
  static List<BoxShadow> glow(Color color, {double alpha = 0.25}) => [
    BoxShadow(color: color.withValues(alpha: alpha), blurRadius: 14, spreadRadius: 1),
  ];

  @override
  BrandTheme copyWith({Color? warning, LinearGradient? gradient}) =>
      BrandTheme(warning: warning ?? this.warning, gradient: gradient ?? this.gradient);

  @override
  BrandTheme lerp(BrandTheme? other, double t) {
    if (other == null) return this;
    return BrandTheme(
      warning: Color.lerp(warning, other.warning, t)!,
      gradient: LinearGradient.lerp(gradient, other.gradient, t)!,
    );
  }
}
