import 'package:intl/intl.dart';

import '../domain/money.dart';

/// Formato monetario único del módulo de Finanzas.
///
/// La app solo maneja Peso Colombiano (COP), pero el estándar visual de
/// las capturas agrupa miles al estilo `1,107,800.00` (no `1.107.800,00`),
/// por eso se usa el patrón explícito con locale `en_US` y el símbolo se
/// antepone a mano. Resultado: `$ 425,500.00`, `$ -682,300.00`.
class FinanceFormatters {
  FinanceFormatters._();

  static const String currencyCode = 'COP';
  static const String currencySymbol = r'$';

  static final NumberFormat _decimal = NumberFormat('#,##0.00', 'en_US');

  static String formatMoney(double amount) {
    final rounded = roundMoney(amount);
    final magnitude = _decimal.format(rounded.abs());
    final sign = rounded < 0 ? '-' : '';
    return '$currencySymbol $sign$magnitude';
  }
}
