import 'package:material_ui/material_ui.dart';

/// Guía de movimiento de Mira+: tres duraciones y una curva.
/// Con «reducir movimiento» del sistema, [of] devuelve [Duration.zero].
abstract final class AppMotion {
  /// Íconos, cambios de color pequeños.
  static const fast = Duration(milliseconds: 150);

  /// Bordes, brillos y tamaños de campos y botones.
  static const base = Duration(milliseconds: 250);

  /// Entradas de bloques (banners), sacudida de error, confirmación de éxito.
  static const slow = Duration(milliseconds: 400);

  static const curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration] o cero si el usuario pidió reducir el movimiento.
  static Duration of(BuildContext context, [Duration duration = base]) =>
      reduced(context) ? Duration.zero : duration;
}
