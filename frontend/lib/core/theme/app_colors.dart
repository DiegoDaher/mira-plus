import 'package:material_ui/material_ui.dart';

/// Mira+ brand palette. The ONLY place where hex colors are defined.
abstract final class AppColors {
  // Identity palette (assets/brand/mira-plus-color-palette.png)
  static const background = Color(0xFF0B0B10); // fondo
  static const surface = Color(0xFF161622); // superficie
  static const primary = Color(0xFF7C3AED); // primario
  static const accent = Color(0xFF67C7FF); // acento
  static const text1 = Color(0xFFF8FAFC); // texto 1
  static const text2 = Color(0xFF94A3B8); // texto 2

  // Derived tones (kept close to the palette)
  static const surfaceHigh = Color(0xFF1F1F2E);
  static const border = Color(0xFF2A2A3C);
  static const onPrimary = text1;
  static const success = Color(0xFF4ADE80);
  static const error = Color(0xFFF87171);

  /// Estados intermedios: Bloq Mayús, contraseña «regular».
  static const warning = Color(0xFFFBBF24);
}
