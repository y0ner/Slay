import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/presentation/widgets/custom_numeric_keypad.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';

void main() {
  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pump();
  }

  testWidgets('teclea, borra y finaliza el importe', (tester) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var value = '';
    var done = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: FinanceTheme.dark,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                Text(
                  value.isEmpty ? 'empty' : value,
                  key: const ValueKey('test_value'),
                ),
                CustomNumericKeypad(
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                  onDone: () => done = true,
                  onClose: () {},
                  accentColor: FinanceColors.expense,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tapKey(tester, 'keypad_2');
    await tapKey(tester, 'keypad_0');
    await tapKey(tester, 'keypad_0');
    await tapKey(tester, 'keypad_0');
    await tapKey(tester, 'keypad_0');
    expect(value, '20000');

    await tapKey(tester, 'keypad_decimal');
    await tapKey(tester, 'keypad_5');
    expect(value, '20000.5');

    await tapKey(tester, 'keypad_backspace');
    expect(value, '20000.');

    await tapKey(tester, 'keypad_done');
    expect(done, isTrue);
  });

  testWidgets('la calculadora suma y aplica el resultado', (tester) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var value = '20000';

    await tester.pumpWidget(
      MaterialApp(
        theme: FinanceTheme.dark,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                Text(value, key: const ValueKey('test_value')),
                CustomNumericKeypad(
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                  onDone: () {},
                  onClose: () {},
                  accentColor: FinanceColors.income,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('keypad_calculator')));
    await tester.pumpAndSettle();

    await tapKey(tester, 'calc_plus');
    await tapKey(tester, 'calc_1');
    await tapKey(tester, 'calc_5');
    await tapKey(tester, 'calc_0');
    await tapKey(tester, 'calc_0');
    await tapKey(tester, 'calc_0');
    await tapKey(tester, 'calc_equals');

    expect(find.text(r'= $ 35,000.00'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('calc_use')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('calc_use')));
    await tester.pumpAndSettle();

    expect(value, '35000');
  });
}
