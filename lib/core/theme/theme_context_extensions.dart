import 'package:flutter/material.dart';
import 'tokens/slay_colors.dart';
import 'tokens/slay_motion.dart';
import 'tokens/slay_spacing.dart';

/// Extensiones ergonómicas para consumir los tokens de diseño directamente
/// desde `BuildContext` sin boilerplate.
extension SlayThemeContext on BuildContext {
  /// Tokens de color semánticos de Slay ([ThemeExtension]).
  SlayColors get colors => SlayColors.of(this);

  /// Tokens de espaciado y métricas táctiles ([ThemeExtension]).
  SlaySpacing get spacing => SlaySpacing.of(this);

  /// Tokens de animación y curvas con soporte para motion reducido ([ThemeExtension]).
  SlayMotion get motion => SlayMotion.of(this);

  /// [ThemeData] activo.
  ThemeData get theme => Theme.of(this);

  /// [ColorScheme] nativo de Material 3.
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// Escala tipográfica [TextTheme] activa.
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Indica si la interfaz se encuentra en modo noche/oscuro.
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
