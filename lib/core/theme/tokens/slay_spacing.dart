import 'package:flutter/material.dart';

/// Tier 2 — Tokens de espaciado y métricas táctiles mediante [ThemeExtension].
///
/// Prohíbe paddings y dimensiones mágicas en la UI (`EdgeInsets.all(17.5)`).
/// Toda vista debe estructurarse según esta escala armónica (2, 4, 8, 12, 16, 24, 32, 48)
/// y garantizar un área táctil mínima de 44×44 pt.
@immutable
class SlaySpacing extends ThemeExtension<SlaySpacing> {
  const SlaySpacing({
    this.xxs = 2.0,
    this.xs = 4.0,
    this.sm = 8.0,
    this.md = 12.0,
    this.lg = 16.0,
    this.xl = 24.0,
    this.xxl = 32.0,
    this.xxxl = 48.0,
    this.minTouchTarget = 44.0,
  });

  final double xxs;
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;
  final double xxxl;

  /// Tamaño mínimo de interactivos táctiles según Apple HIG y Android (44pt).
  final double minTouchTarget;

  // ── Helpers EdgeInsets ──────────────────────────────────────────
  EdgeInsets get insetsZero => EdgeInsets.zero;
  EdgeInsets get insetsXxs => EdgeInsets.all(xxs);
  EdgeInsets get insetsXs => EdgeInsets.all(xs);
  EdgeInsets get insetsSm => EdgeInsets.all(sm);
  EdgeInsets get insetsMd => EdgeInsets.all(md);
  EdgeInsets get insetsLg => EdgeInsets.all(lg);
  EdgeInsets get insetsXl => EdgeInsets.all(xl);
  EdgeInsets get insetsXxl => EdgeInsets.all(xxl);

  EdgeInsets get horizontalXs => EdgeInsets.symmetric(horizontal: xs);
  EdgeInsets get horizontalSm => EdgeInsets.symmetric(horizontal: sm);
  EdgeInsets get horizontalMd => EdgeInsets.symmetric(horizontal: md);
  EdgeInsets get horizontalLg => EdgeInsets.symmetric(horizontal: lg);
  EdgeInsets get horizontalXl => EdgeInsets.symmetric(horizontal: xl);

  EdgeInsets get verticalXs => EdgeInsets.symmetric(vertical: xs);
  EdgeInsets get verticalSm => EdgeInsets.symmetric(vertical: sm);
  EdgeInsets get verticalMd => EdgeInsets.symmetric(vertical: md);
  EdgeInsets get verticalLg => EdgeInsets.symmetric(vertical: lg);
  EdgeInsets get verticalXl => EdgeInsets.symmetric(vertical: xl);

  EdgeInsets get cardPadding => EdgeInsets.symmetric(horizontal: md, vertical: sm);
  EdgeInsets get screenPadding => EdgeInsets.symmetric(horizontal: lg, vertical: md);

  // ── Helpers SizedBox Spacers ─────────────────────────────────────
  SizedBox get gapXxs => SizedBox(width: xxs, height: xxs);
  SizedBox get gapXs => SizedBox(width: xs, height: xs);
  SizedBox get gapSm => SizedBox(width: sm, height: sm);
  SizedBox get gapMd => SizedBox(width: md, height: md);
  SizedBox get gapLg => SizedBox(width: lg, height: lg);
  SizedBox get gapXl => SizedBox(width: xl, height: xl);
  SizedBox get gapXxl => SizedBox(width: xxl, height: xxl);

  SizedBox get hGapSm => SizedBox(width: sm);
  SizedBox get hGapMd => SizedBox(width: md);
  SizedBox get hGapLg => SizedBox(width: lg);

  SizedBox get vGapXs => SizedBox(height: xs);
  SizedBox get vGapSm => SizedBox(height: sm);
  SizedBox get vGapMd => SizedBox(height: md);
  SizedBox get vGapLg => SizedBox(height: lg);
  SizedBox get vGapXl => SizedBox(height: xl);

  static const defaultSpacing = SlaySpacing();

  static SlaySpacing of(BuildContext context) {
    final ext = Theme.of(context).extension<SlaySpacing>();
    return ext ?? defaultSpacing;
  }

  @override
  SlaySpacing copyWith({
    double? xxs,
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? xxl,
    double? xxxl,
    double? minTouchTarget,
  }) {
    return SlaySpacing(
      xxs: xxs ?? this.xxs,
      xs: xs ?? this.xs,
      sm: sm ?? this.sm,
      md: md ?? this.md,
      lg: lg ?? this.lg,
      xl: xl ?? this.xl,
      xxl: xxl ?? this.xxl,
      xxxl: xxxl ?? this.xxxl,
      minTouchTarget: minTouchTarget ?? this.minTouchTarget,
    );
  }

  @override
  SlaySpacing lerp(ThemeExtension<SlaySpacing>? other, double t) {
    if (other is! SlaySpacing) return this;
    return SlaySpacing(
      xxs: (xxs + (other.xxs - xxs) * t),
      xs: (xs + (other.xs - xs) * t),
      sm: (sm + (other.sm - sm) * t),
      md: (md + (other.md - md) * t),
      lg: (lg + (other.lg - lg) * t),
      xl: (xl + (other.xl - xl) * t),
      xxl: (xxl + (other.xxl - xxl) * t),
      xxxl: (xxxl + (other.xxxl - xxxl) * t),
      minTouchTarget:
          (minTouchTarget + (other.minTouchTarget - minTouchTarget) * t),
    );
  }
}
