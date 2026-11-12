import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/screens/total_stats_screen.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';

void main() {
  final updatedAt = DateTime(2026, 11, 4, 12);
  final accounts = [
    FinanceAccount(
      id: 'cash',
      name: 'Cash',
      type: FinanceAccountType.cash,
      currentBalance: 217700,
      updatedAt: updatedAt,
    ),
  ];
  final transactions = [
    FinanceTransaction(
      id: 'income-nov',
      type: FinanceTransactionType.income,
      amount: 425500,
      accountId: 'cash',
      date: DateTime(2026, 11, 2, 9),
      updatedAt: updatedAt,
    ),
    FinanceTransaction(
      id: 'expense-nov',
      type: FinanceTransactionType.expense,
      amount: 1107800,
      accountId: 'cash',
      date: DateTime(2026, 11, 2, 10),
      updatedAt: updatedAt,
    ),
    FinanceTransaction(
      id: 'income-oct',
      type: FinanceTransactionType.income,
      amount: 900000,
      accountId: 'cash',
      date: DateTime(2026, 10, 10, 9),
      updatedAt: updatedAt,
    ),
  ];

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        financeRangeTransactionsProvider.overrideWith(
          (ref, range) => Stream.value(transactions),
        ),
        financeVisibleAccountsProvider.overrideWith(
          (ref) => Stream.value(accounts),
        ),
      ],
      child: MaterialApp(
        theme: FinanceTheme.dark,
        home: TotalStatsScreen(initialMonth: DateTime(2026, 11)),
      ),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('muestra saldo, histórico y comparativa mensual', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Estadísticas totales'), findsOneWidget);
    expect(find.text('nov 2026'), findsOneWidget);
    expect(find.byKey(const Key('total_stats_balance')), findsOneWidget);
    expect(find.text(r'$ 217,700.00'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);

    await tester.dragUntilVisible(
      find.byKey(const Key('total_stats_bar_chart')),
      find.byKey(const Key('total_stats_list')),
      const Offset(0, -220),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('Ingresos vs gastos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('navega al mes anterior y conserva las gráficas', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('total_stats_previous')));
    await tester.pumpAndSettle();

    expect(find.text('oct 2026'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renderiza a 320 de ancho sin desbordamientos', (tester) async {
    await pumpScreen(tester, size: const Size(320, 720));

    expect(find.byKey(const Key('total_stats_line_chart')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin cuentas visibles muestra un estado vacío', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financeRangeTransactionsProvider.overrideWith(
            (ref, range) => Stream.value(const <FinanceTransaction>[]),
          ),
          financeVisibleAccountsProvider.overrideWith(
            (ref) => Stream.value(const <FinanceAccount>[]),
          ),
        ],
        child: MaterialApp(
          theme: FinanceTheme.dark,
          home: TotalStatsScreen(initialMonth: DateTime(2026, 11)),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Aún no hay cuentas visibles'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
