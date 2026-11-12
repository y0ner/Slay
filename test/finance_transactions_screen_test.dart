import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/screens/transactions_screen.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';

void main() {
  final updatedAt = DateTime(2026, 7, 16, 12);

  final accounts = [
    FinanceAccount(
      id: 'accounts',
      name: 'Accounts',
      type: FinanceAccountType.account,
      currentBalance: 1000000,
      updatedAt: updatedAt,
    ),
    FinanceAccount(
      id: 'cash',
      name: 'Cash',
      type: FinanceAccountType.cash,
      currentBalance: 500000,
      updatedAt: updatedAt,
    ),
  ];

  final categories = [
    FinanceCategory(
      id: 'beca',
      name: 'Beca 🎓',
      type: FinanceCategoryType.income,
      icon: '💵',
      color: '#FACC15',
      updatedAt: updatedAt,
    ),
    FinanceCategory(
      id: 'other',
      name: 'Other',
      type: FinanceCategoryType.expense,
      color: '#FA5252',
      updatedAt: updatedAt,
    ),
    FinanceCategory(
      id: 'temu',
      name: 'Temu',
      type: FinanceCategoryType.expense,
      color: '#FB923C',
      updatedAt: updatedAt,
    ),
  ];

  final transactions = [
    FinanceTransaction(
      id: 'income-1',
      type: FinanceTransactionType.income,
      amount: 400000,
      accountId: 'accounts',
      categoryId: 'beca',
      date: DateTime(2026, 7, 16, 7),
      note: 'Pago',
      updatedAt: updatedAt,
    ),
    FinanceTransaction(
      id: 'expense-1',
      type: FinanceTransactionType.expense,
      amount: 932000,
      accountId: 'accounts',
      categoryId: 'other',
      date: DateTime(2026, 7, 16, 10),
      note: 'Temu',
      updatedAt: updatedAt,
    ),
    FinanceTransaction(
      id: 'expense-2',
      type: FinanceTransactionType.expense,
      amount: 148800,
      accountId: 'cash',
      categoryId: 'temu',
      date: DateTime(2026, 7, 15, 9),
      description: 'Mercado del barrio',
      updatedAt: updatedAt,
    ),
  ];

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        financeMonthlyTransactionsProvider.overrideWith(
          (ref, month) => Stream.value(transactions),
        ),
        financeYearTransactionsProvider.overrideWith(
          (ref, year) => Stream.value(transactions),
        ),
        financeAllTransactionsProvider.overrideWith(
          (ref) => Stream.value(transactions),
        ),
        financeVisibleAccountsProvider.overrideWith(
          (ref) => Stream.value(accounts),
        ),
        financeAllCategoriesProvider.overrideWith(
          (ref) => Stream.value(categories),
        ),
      ],
      child: MaterialApp(
        theme: FinanceTheme.dark,
        home: Scaffold(
          body: TransactionsScreen(initialMonth: DateTime(2026, 7)),
        ),
      ),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(430, 932),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('Diario agrupa por fecha y muestra categoría, nota y cuenta', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.byKey(const Key('transactions_screen')), findsOneWidget);
    expect(find.text('Diario'), findsOneWidget);
    expect(find.text('Calendario'), findsOneWidget);
    expect(find.text('Mensual'), findsOneWidget);
    expect(find.text('jul 2026'), findsOneWidget);
    expect(find.text(r'$ -680,800.00'), findsOneWidget);

    expect(
      find.byKey(const ValueKey('finance_day_2026-07-16')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_day_2026-07-15')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_transaction_income-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_transaction_expense-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_transaction_expense-2')),
      findsOneWidget,
    );

    expect(find.text('Beca 🎓'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Temu'), findsWidgets);
    expect(find.text('Pago'), findsOneWidget);
    expect(find.text('Accounts'), findsNWidgets(2));
    expect(find.text('Cash'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Calendario pinta la matriz y abre el detalle del día', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const ValueKey('finance_view_tab_calendar')));
    await tester.pumpAndSettle();

    expect(find.text('dom'), findsOneWidget);
    expect(find.text('lun'), findsOneWidget);
    expect(find.text('sáb'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('finance_calendar_day_2026-07-16')),
      findsOneWidget,
    );
    expect(find.text(r'$ 400,000.00'), findsWidgets);
    expect(find.text(r'$ 932,000.00'), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey('finance_calendar_day_2026-07-16')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('finance_day_detail_sheet')), findsOneWidget);
    expect(find.text('Detalle del día'), findsOneWidget);
    expect(find.text('jue 16 jul 2026'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('finance_day_detail_sheet')),
        matching: find.text(r'$ -532,000.00'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_transaction_income-1')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('finance_day_detail_close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('finance_day_detail_sheet')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('busca por nota y descripción en todos los movimientos', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('finance_search_toggle')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('finance_search_field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('finance_search_field')),
      'Mercado',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('finance_filtered_results')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('finance_transaction_expense-2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_transaction_expense-1')),
      findsNothing,
    );
    expect(find.text('1 resultado'), findsOneWidget);
    expect(find.text('Resultados de búsqueda'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtra por cuenta y muestra el contador de filtros', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('finance_filter_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('finance_filter_sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('finance_filter_account')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('finance_filter_apply')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('finance_filter_badge')), findsOneWidget);
    expect(find.byKey(const Key('finance_filter_results_bar')), findsOneWidget);
    expect(find.text('1 resultado · 1 filtro'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('finance_transaction_expense-2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_transaction_expense-1')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('finance_transaction_income-1')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mensual muestra meses y despliega semanas del mes elegido', (
    tester,
  ) async {
    await pumpScreen(tester, size: const Size(360, 800));

    await tester.tap(find.byKey(const ValueKey('finance_view_tab_monthly')));
    await tester.pumpAndSettle();

    expect(find.text('2026'), findsOneWidget);
    expect(find.text('nov'), findsOneWidget);
    expect(find.text('jul'), findsOneWidget);
    expect(find.byKey(const ValueKey('finance_month_7')), findsOneWidget);
    expect(find.text('26.07 ~ 01.08'), findsOneWidget);
    expect(find.text('12.07 ~ 18.07'), findsOneWidget);
    expect(find.text(r'$ -680,800.00'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('finance_month_9')));
    await tester.pumpAndSettle();

    expect(find.text('26.07 ~ 01.08'), findsNothing);
    expect(find.text('27.09 ~ 03.10'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
