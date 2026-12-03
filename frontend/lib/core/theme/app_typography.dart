import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Sora (titles) · Inter (body) · JetBrains Mono (eyebrow labels).
/// Fonts are variable TTFs, so every weight is also set as a `wght` axis.
abstract final class AppTypography {
  static const sora = 'Sora';
  static const inter = 'Inter';
  static const mono = 'JetBrainsMono';

  static TextStyle _style(
    String family,
    double size,
    FontWeight weight, {
    Color color = AppColors.text1,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextTheme textTheme = TextTheme(
    displayLarge: _style(sora, 48, FontWeight.w700, height: 1.05, letterSpacing: -1.6),
    displayMedium: _style(sora, 40, FontWeight.w700, height: 1.05, letterSpacing: -1.2),
    headlineMedium: _style(sora, 26, FontWeight.w700, letterSpacing: -0.6),
    headlineSmall: _style(sora, 22, FontWeight.w700, letterSpacing: -0.4),
    titleLarge: _style(sora, 20, FontWeight.w800, letterSpacing: -0.4),
    titleMedium: _style(sora, 16, FontWeight.w600, letterSpacing: -0.2),
    titleSmall: _style(sora, 14, FontWeight.w600),
    bodyLarge: _style(inter, 15, FontWeight.w400, color: AppColors.text2, height: 1.55),
    bodyMedium: _style(inter, 14, FontWeight.w400, color: AppColors.text2, height: 1.5),
    bodySmall: _style(inter, 12, FontWeight.w400, color: AppColors.text2),
    labelLarge: _style(inter, 14, FontWeight.w600),
    labelMedium: _style(inter, 13, FontWeight.w500),
    // Eyebrow / technical labels: "ENTORNO DE DEMOSTRACIÓN", "EXPLORAR"
    labelSmall: _style(mono, 10.5, FontWeight.w500, color: AppColors.text2, letterSpacing: 1.4),
  );
}
