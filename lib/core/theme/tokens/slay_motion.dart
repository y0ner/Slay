import 'package:flutter/material.dart';

/// Tier 2 — Tokens de movimiento y animación mediante [ThemeExtension].
///
/// Gestiona las curvas de animación y duraciones de Slay. Si el usuario activa
/// "Reducir movimiento" en la accesibilidad del sistema operativo, [resolve]
/// colapsa inmediatamente la duración a [Duration.zero] para cumplir estrictamente
/// con las directrices de accesibilidad y 60fps.
@immutable
class SlayMotion extends ThemeExtension<SlayMotion> {
  const SlayMotion({
    this.instant = Duration.zero,
    this.fast = const Duration(milliseconds: 150),
    this.normal = const Duration(milliseconds: 250),
    this.slow = const Duration(milliseconds: 400),
    this.enterCurve = Curves.easeOutCubic,
    this.exitCurve = Curves.easeInCubic,
    this.standardCurve = Curves.easeInOutCubic,
  });

  final Duration instant;
  final Duration fast;
  final Duration normal;
  final Duration slow;

  final Curve enterCurve;
  final Curve exitCurve;
  final Curve standardCurve;

  static const defaultMotion = SlayMotion();

  /// Resuelve la duración considerando la accesibilidad del dispositivo.
  /// Si el sistema tiene activado "Reducir movimiento", colapsa a [Duration.zero].
  Duration resolve(BuildContext context, Duration duration) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }

  static SlayMotion of(BuildContext context) {
    final ext = Theme.of(context).extension<SlayMotion>();
    return ext ?? defaultMotion;
  }

  @override
  SlayMotion copyWith({
    Duration? instant,
    Duration? fast,
    Duration? normal,
    Duration? slow,
    Curve? enterCurve,
    Curve? exitCurve,
    Curve? standardCurve,
  }) {
    return SlayMotion(
      instant: instant ?? this.instant,
      fast: fast ?? this.fast,
      normal: normal ?? this.normal,
      slow: slow ?? this.slow,
      enterCurve: enterCurve ?? this.enterCurve,
      exitCurve: exitCurve ?? this.exitCurve,
      standardCurve: standardCurve ?? this.standardCurve,
    );
  }

  @override
  SlayMotion lerp(ThemeExtension<SlayMotion>? other, double t) {
    if (other is! SlayMotion) return this;
    return this; // Snap deliberate para motion
  }
}
