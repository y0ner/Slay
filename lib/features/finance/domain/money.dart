/// Redondeo monetario del módulo de Finanzas.
///
/// Se trabaja con `double` porque el schema Drift usa `RealColumn`, pero
/// cada operación se normaliza a 2 decimales para que los saldos no
/// acumulen ruido binario (`0.1 + 0.2 == 0.30000000000000004`).
double roundMoney(double value) {
  if (!value.isFinite) return 0;
  return (value * 100).roundToDouble() / 100;
}
