import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/core/amount_expression.dart';

void main() {
  group('evaluateFinanceExpression', () {
    test('suma importes', () {
      expect(evaluateFinanceExpression('20000 + 15000'), 35000);
    });

    test('resta importes', () {
      expect(evaluateFinanceExpression('5000 - 1500'), 3500);
    });

    test('respeta la precedencia de multiplicación y división', () {
      expect(evaluateFinanceExpression('20000 * 0.19'), 3800);
      expect(evaluateFinanceExpression('100 / 3'), 33.33);
      expect(evaluateFinanceExpression('100 + 20 * 3'), 160);
    });

    test('acepta decimales, signos y espacios', () {
      expect(evaluateFinanceExpression(' 20000.50 '), 20000.5);
      expect(evaluateFinanceExpression('-5 + 10'), 5);
      expect(evaluateFinanceExpression('1,500.25'), 1500.25);
    });

    test('rechaza expresiones incompletas o inválidas', () {
      expect(evaluateFinanceExpression(''), isNull);
      expect(evaluateFinanceExpression('20000 +'), isNull);
      expect(evaluateFinanceExpression('hola'), isNull);
      expect(evaluateFinanceExpression('1..2'), isNull);
    });

    test('rechaza la división por cero', () {
      expect(evaluateFinanceExpression('100 / 0'), isNull);
    });
  });

  group('formatFinanceInput', () {
    test('agrupa miles mientras se escribe', () {
      expect(formatFinanceInput('20000'), '20,000');
      expect(formatFinanceInput('1107800'), '1,107,800');
      expect(formatFinanceInput('0'), '0');
    });

    test('conserva decimales, signo y punto final', () {
      expect(formatFinanceInput('20000.5'), '20,000.5');
      expect(formatFinanceInput('20000.'), '20,000.');
      expect(formatFinanceInput('-20000'), '-20,000');
    });

    test('deja las expresiones sin tocar', () {
      expect(formatFinanceInput('20000-15000'), '20000-15000');
    });
  });
}
