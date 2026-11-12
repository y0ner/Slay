import 'package:flutter/material.dart';

/// Tier 1 — Primitivas de diseño de Slay.
///
/// Este es el ÚNICO lugar del sistema donde se definen valores hexadecimales
/// puros. Los widgets nunca leen esta clase directamente; leen los tokens
/// semánticos a través de [SlayColors] y [ThemeExtension].
abstract final class SlayPrimitives {
  // ── Modo Día: papel cálido con tinta marrón y acento quemado ─────
  static const Color dayBg = Color(0xFFFDF6EF);
  static const Color dayFg = Color(0xFF3B2D24);
  static const Color dayMuted = Color(0xFF7A6152);
  static const Color dayLine = Color(0xFFE8D9C8);
  static const Color dayPanel = Color(0xFFF7ECE1);
  static const Color dayPanelSubtle = Color(0xFFF2E3D4);
  static const Color dayAccent = Color(0xFFC2410C);
  static const Color dayHeart = Color(0xFFB91C3C);
  static const Color dayOk = Color(0xFF2F7A3B);
  static const Color dayBuilding = Color(0xFF8A5A00);

  // ── Modo Noche: terminal templada con tinta tierra clara ────────
  static const Color nightBg = Color(0xFF17110D);
  static const Color nightFg = Color(0xFFF3E7DB);
  static const Color nightMuted = Color(0xFFAD9483);
  static const Color nightLine = Color(0xFF382B21);
  static const Color nightPanel = Color(0xFF1F1813);
  static const Color nightPanelSubtle = Color(0xFF261E18);
  static const Color nightAccent = Color(0xFFFC784B);
  static const Color nightHeart = Color(0xFFF2758C);
  static const Color nightOk = Color(0xFF6FBF7D);
  static const Color nightBuilding = Color(0xFFD9A441);

  // ── Paleta Semántica de Gráficos y Finanzas (Contrastada y Vibrante)
  static const Color chartCoral = Color(0xFFFF5D5D);
  static const Color chartOrange = Color(0xFFFF8E3C);
  static const Color chartYellow = Color(0xFFFFC043);
  static const Color chartBrightYellow = Color(0xFFFFDE59);
  static const Color chartLime = Color(0xFF8CE99A);
  static const Color chartTeal = Color(0xFF20C997);
  static const Color chartPurple = Color(0xFFB197FC);
  static const Color chartCyan = Color(0xFF3BC9DB);
  static const Color chartBlue = Color(0xFF4DABF7);

  // ── Familias tipográficas nativas de Slay ───────────────────────
  static const String monoFamily = 'GeistMono';
  static const String pixelFamily = 'GeistPixel';
}
