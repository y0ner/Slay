import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/screens/stats_screen.dart';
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
  final categories = [
    FinanceCategory(
      id: 'salary',
      name: 'Salario',
      type: FinanceCategoryType.income,
      icon: '💵',
      color: '#FACC15',
      updatedAt: updatedAt,
    ),
    FinanceCategory(
      id: 'beca',
      name: 'Beca 🎓',
      type: FinanceCategoryType.income,
      icon: '💵',
      color: '#EAB308',
      updatedAt: updatedAt,
    ),
    FinanceCategory(
      id: 'other',
      name: 'Other',
      type: FinanceCategoryType.expense,
      icon: '•',
      color: '#FA5252',
      updatedAt: updatedAt,
    ),
    FinanceCategory(
      id: 'food',
      name: 'Comida',
      type: FinanceCategoryType.expense,
      icon: '🍛',
      color: '#FB923C',
      updatedAt: updatedAt,
    ),
  ];
  final transactions = [
    FinanceTransaction(
      id: 'income-salary',
      type: FinanceTransactionType.income,
      amount: 200000,
      accountId: 'cash',
      categoryId: 'salary',
      date: DateTime(2026, 11, 2, 9),
      updatedAt: updatedAt,
    ),
    FinanceTransaction(
      id: 'income-beca',
      type: FinanceTransactionType.income,
      amount: 100000,
      accountId: 'cash',
      categoryId: 'beca',
      date: DateTime(2026, 11, 3, 9),
      updatedAt: updatedAt,
    ),
    FinanceTransaction(
      id: 'expense-other',
      type: FinanceTransactionType.expense,
      amount: 90000,
      accountId: 'cash',
      categoryId: 'other',
      date: DateTime(2026, 11, 2, 10),
      updatedAt: updatedAt,
    ),
    FinanceTransaction(
      id: 'expense-food',
      type: FinanceTransactionType.expense,
      amount: 10000,
      accountId: 'cash',
      categoryId: 'food',
      date: DateTime(2026, 11, 4, 10),
      updatedAt: updatedAt,
    ),
  ];

  Widget buildApp({List<FinanceTransaction>? data}) {
    return ProviderScope(
      overrides: [
        financeRangeTransactionsProvider.overrideWith(
          (ref, range) => Stream.value(data ?? transactions),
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
        home: Scaffold(body: StatsScreen(initialDate: DateTime(2026, 11, 4))),
      ),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    List<FinanceTransaction>? data,
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp(data: data));
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('muestra el pie chart y las categorías de ingreso', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.byKey(const Key('stats_screen')), findsOneWidget);
    expect(find.text('nov 2026'), findsOneWidget);
    expect(find.byKey(const Key('stats_pie_chart')), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);
    expect(find.byKey(const ValueKey('stats_category_salary')), findsOneWidget);
    expect(find.byKey(const ValueKey('stats_category_beca')), findsOneWidget);
    expect(find.text('Salario'), findsWidgets);
    expect(find.text('Beca 🎓'), findsWidgets);
    expect(find.text(r'$ 300,000.00'), findsWidgets);
    expect(find.text(r'$ 200,000.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('alterna a gastos y ordena las categorías por monto', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('stats_mode_expense')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('stats_category_other')), findsOneWidget);
    expect(find.byKey(const ValueKey('stats_category_food')), findsOneWidget);
    expect(find.text(r'$ 100,000.00'), findsWidgets);
    expect(find.text('Other'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el selector de período ofrece Semanal, Mensual, Anual y rango', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('stats_period_menu')));
    await tester.pumpAndSettle();

    expect(find.text('Semanal'), findsOneWidget);
    expect(find.text('Mensual'), findsWidgets);
    expect(find.text('Anual'), findsOneWidget);
    expect(find.text('Según un período'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('stats_period_weekly')));
    await tester.pumpAndSettle();

    expect(find.text('01.11 ~ 07.11 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renderiza a 320 de ancho sin desbordamientos', (tester) async {
    await pumpScreen(tester, size: const Size(320, 640));

    expect(find.byKey(const Key('stats_pie_chart')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el estado vacío aparece cuando no hay movimientos', (
    tester,
  ) async {
    await pumpScreen(tester, data: const <FinanceTransaction>[]);

    expect(find.byKey(const Key('stats_empty')), findsOneWidget);
    expect(find.text('Sin ingresos en este período'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('muestra todas las categorías reales sin agruparlas en Otros cuando hay más de 6', (
    tester,
  ) async {
    final manyCategories = [
      for (var i = 1; i <= 8; i++)
        FinanceCategory(
          id: 'cat-$i',
          name: 'Categoría $i',
          type: FinanceCategoryType.expense,
          icon: '🏷️',
          updatedAt: updatedAt,
        ),
    ];
    final manyTransactions = [
      for (var i = 1; i <= 8; i++)
        FinanceTransaction(
          id: 'tx-$i',
          type: FinanceTransactionType.expense,
          amount: (10000 * i).toDouble(),
          accountId: 'cash',
          categoryId: 'cat-$i',
          date: DateTime(2026, 11, 2, 10),
          updatedAt: updatedAt,
        ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financeRangeTransactionsProvider.overrideWith(
            (ref, range) => Stream.value(manyTransactions),
          ),
          financeVisibleAccountsProvider.overrideWith(
            (ref) => Stream.value(accounts),
          ),
          financeAllCategoriesProvider.overrideWith(
            (ref) => Stream.value(manyCategories),
          ),
        ],
        child: MaterialApp(
          theme: FinanceTheme.dark,
          home: Scaffold(body: StatsScreen(initialDate: DateTime(2026, 11, 4))),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Cambiar a pestaña de Gastos
    await tester.tap(find.byKey(const Key('stats_mode_expense')));
    await tester.pumpAndSettle();

    // Verificar que todas las 8 categorías aparecen en pantalla
    for (var i = 1; i <= 8; i++) {
      expect(find.text('Categoría $i'), findsWidgets);
    }
    // Asegurar que no se genera ninguna categoría artificial "Otros"
    expect(find.text('Otros'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
