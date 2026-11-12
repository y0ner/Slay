import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/core/finance_formatters.dart';

void main() {
  group('FinanceFormatters.formatMoney (COP)', () {
    test(r'usa el estándar de las capturas: $ #,##0.00', () {
      expect(FinanceFormatters.formatMoney(425500), r'$ 425,500.00');
      expect(FinanceFormatters.formatMoney(27000), r'$ 27,000.00');
      expect(FinanceFormatters.formatMoney(1107800), r'$ 1,107,800.00');
      expect(FinanceFormatters.formatMoney(0), r'$ 0.00');
    });

    test('mantiene el signo negativo al lado del símbolo', () {
      expect(FinanceFormatters.formatMoney(-682300), r'$ -682,300.00');
    });

    test('redondea a dos decimales', () {
      expect(FinanceFormatters.formatMoney(1107800.5), r'$ 1,107,800.50');
      expect(FinanceFormatters.formatMoney(0.004), r'$ 0.00');
      expect(FinanceFormatters.formatMoney(0.005), r'$ 0.01');
    });

    test('la app solo maneja pesos colombianos', () {
      expect(FinanceFormatters.currencyCode, 'COP');
      expect(FinanceFormatters.currencySymbol, r'$');
    });
  });
}
