import 'package:flutter/material.dart';
import 'slay_primitives.dart';

/// Tier 2 — Tokens semánticos de color expuestos mediante [ThemeExtension].
///
/// Los widgets consumen exclusivamente estos roles semánticos a través de
/// `SlayColors.of(context)` o `context.colors`, nunca primitivas directas.
@immutable
class SlayColors extends ThemeExtension<SlayColors> {
  const SlayColors({
    required this.bg,
    required this.fg,
    required this.muted,
    required this.line,
    required this.panel,
    required this.panelSubtle,
    required this.accent,
    required this.heart,
    required this.ok,
    required this.building,
    required this.card,
    required this.cardSubtle,
    required this.cardBorder,
    required this.divider,
    required this.chartCoral,
    required this.chartOrange,
    required this.chartYellow,
    required this.chartBrightYellow,
    required this.chartLime,
    required this.chartTeal,
    required this.chartPurple,
    required this.chartCyan,
    required this.chartBlue,
  });

  final Color bg;
  final Color fg;
  final Color muted;
  final Color line;
  final Color panel;
  final Color panelSubtle;
  final Color accent;
  final Color heart;
  final Color ok;
  final Color building;
  final Color card;
  final Color cardSubtle;
  final Color cardBorder;
  final Color divider;

  // Gráficos y categorías
  final Color chartCoral;
  final Color chartOrange;
  final Color chartYellow;
  final Color chartBrightYellow;
  final Color chartLime;
  final Color chartTeal;
  final Color chartPurple;
  final Color chartCyan;
  final Color chartBlue;

  /// Paleta cíclica para gráficos de distribución.
  List<Color> get chartPalette => [
    chartCoral,
    chartOrange,
    chartYellow,
    chartBrightYellow,
    chartLime,
    chartTeal,
    chartPurple,
    chartCyan,
    chartBlue,
  ];

  /// Instancia para tema Claro (Day).
  static const light = SlayColors(
    bg: SlayPrimitives.dayBg,
    fg: SlayPrimitives.dayFg,
    muted: SlayPrimitives.dayMuted,
    line: SlayPrimitives.dayLine,
    panel: SlayPrimitives.dayPanel,
    panelSubtle: SlayPrimitives.dayPanelSubtle,
    accent: SlayPrimitives.dayAccent,
    heart: SlayPrimitives.dayHeart,
    ok: SlayPrimitives.dayOk,
    building: SlayPrimitives.dayBuilding,
    card: SlayPrimitives.dayPanel,
    cardSubtle: SlayPrimitives.dayPanelSubtle,
    cardBorder: SlayPrimitives.dayLine,
    divider: SlayPrimitives.dayLine,
    chartCoral: SlayPrimitives.chartCoral,
    chartOrange: SlayPrimitives.chartOrange,
    chartYellow: SlayPrimitives.chartYellow,
    chartBrightYellow: SlayPrimitives.chartBrightYellow,
    chartLime: SlayPrimitives.chartLime,
    chartTeal: SlayPrimitives.chartTeal,
    chartPurple: SlayPrimitives.chartPurple,
    chartCyan: SlayPrimitives.chartCyan,
    chartBlue: SlayPrimitives.chartBlue,
  );

  /// Instancia para tema Oscuro (Night).
  static const dark = SlayColors(
    bg: SlayPrimitives.nightBg,
    fg: SlayPrimitives.nightFg,
    muted: SlayPrimitives.nightMuted,
    line: SlayPrimitives.nightLine,
    panel: SlayPrimitives.nightPanel,
    panelSubtle: SlayPrimitives.nightPanelSubtle,
    accent: SlayPrimitives.nightAccent,
    heart: SlayPrimitives.nightHeart,
    ok: SlayPrimitives.nightOk,
    building: SlayPrimitives.nightBuilding,
    card: SlayPrimitives.nightPanel,
    cardSubtle: SlayPrimitives.nightPanelSubtle,
    cardBorder: SlayPrimitives.nightLine,
    divider: SlayPrimitives.nightLine,
    chartCoral: SlayPrimitives.chartCoral,
    chartOrange: SlayPrimitives.chartOrange,
    chartYellow: SlayPrimitives.chartYellow,
    chartBrightYellow: SlayPrimitives.chartBrightYellow,
    chartLime: SlayPrimitives.chartLime,
    chartTeal: SlayPrimitives.chartTeal,
    chartPurple: SlayPrimitives.chartPurple,
    chartCyan: SlayPrimitives.chartCyan,
    chartBlue: SlayPrimitives.chartBlue,
  );

  /// Obtiene los tokens de color del contexto activo.
  static SlayColors of(BuildContext context) {
    final ext = Theme.of(context).extension<SlayColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark
        ? dark
        : light;
  }

  @override
  SlayColors copyWith({
    Color? bg,
    Color? fg,
    Color? muted,
    Color? line,
    Color? panel,
    Color? panelSubtle,
    Color? accent,
    Color? heart,
    Color? ok,
    Color? building,
    Color? card,
    Color? cardSubtle,
    Color? cardBorder,
    Color? divider,
    Color? chartCoral,
    Color? chartOrange,
    Color? chartYellow,
    Color? chartBrightYellow,
    Color? chartLime,
    Color? chartTeal,
    Color? chartPurple,
    Color? chartCyan,
    Color? chartBlue,
  }) {
    return SlayColors(
      bg: bg ?? this.bg,
      fg: fg ?? this.fg,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      panel: panel ?? this.panel,
      panelSubtle: panelSubtle ?? this.panelSubtle,
      accent: accent ?? this.accent,
      heart: heart ?? this.heart,
      ok: ok ?? this.ok,
      building: building ?? this.building,
      card: card ?? this.card,
      cardSubtle: cardSubtle ?? this.cardSubtle,
      cardBorder: cardBorder ?? this.cardBorder,
      divider: divider ?? this.divider,
      chartCoral: chartCoral ?? this.chartCoral,
      chartOrange: chartOrange ?? this.chartOrange,
      chartYellow: chartYellow ?? this.chartYellow,
      chartBrightYellow: chartBrightYellow ?? this.chartBrightYellow,
      chartLime: chartLime ?? this.chartLime,
      chartTeal: chartTeal ?? this.chartTeal,
      chartPurple: chartPurple ?? this.chartPurple,
      chartCyan: chartCyan ?? this.chartCyan,
      chartBlue: chartBlue ?? this.chartBlue,
    );
  }

  @override
  SlayColors lerp(ThemeExtension<SlayColors>? other, double t) {
    if (other is! SlayColors) return this;
    return SlayColors(
      bg: Color.lerp(bg, other.bg, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      panelSubtle: Color.lerp(panelSubtle, other.panelSubtle, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      heart: Color.lerp(heart, other.heart, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      building: Color.lerp(building, other.building, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardSubtle: Color.lerp(cardSubtle, other.cardSubtle, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      chartCoral: Color.lerp(chartCoral, other.chartCoral, t)!,
      chartOrange: Color.lerp(chartOrange, other.chartOrange, t)!,
      chartYellow: Color.lerp(chartYellow, other.chartYellow, t)!,
      chartBrightYellow:
          Color.lerp(chartBrightYellow, other.chartBrightYellow, t)!,
      chartLime: Color.lerp(chartLime, other.chartLime, t)!,
      chartTeal: Color.lerp(chartTeal, other.chartTeal, t)!,
      chartPurple: Color.lerp(chartPurple, other.chartPurple, t)!,
      chartCyan: Color.lerp(chartCyan, other.chartCyan, t)!,
      chartBlue: Color.lerp(chartBlue, other.chartBlue, t)!,
    );
  }
}
