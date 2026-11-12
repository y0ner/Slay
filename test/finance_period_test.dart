import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/core/finance_period.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';

void main() {
  final updatedAt = DateTime(2026, 7, 16, 12);

  FinanceTransaction transaction({
    required String id,
    required FinanceTransactionType type,
    required double amount,
    required DateTime date,
    String accountId = 'accounts',
    String? categoryId,
    String? note,
  }) {
    return FinanceTransaction(
      id: id,
      type: type,
      amount: amount,
      accountId: accountId,
      categoryId: categoryId,
      date: date,
      note: note,
      updatedAt: updatedAt,
    );
  }

  final julyTransactions = [
    transaction(
      id: 'income-1',
      type: FinanceTransactionType.income,
      amount: 400000,
      date: DateTime(2026, 7, 16, 7),
      categoryId: 'beca',
      note: 'Pago',
    ),
    transaction(
      id: 'expense-1',
      type: FinanceTransactionType.expense,
      amount: 932000,
      date: DateTime(2026, 7, 16, 10),
      categoryId: 'other',
      note: 'Temu',
    ),
    transaction(
      id: 'expense-2',
      type: FinanceTransactionType.expense,
      amount: 148800,
      date: DateTime(2026, 7, 15, 9),
      accountId: 'cash',
      categoryId: 'temu',
    ),
    // Fuera del mes: no debe entrar en las semanas de julio.
    transaction(
      id: 'august-1',
      type: FinanceTransactionType.expense,
      amount: 5000,
      date: DateTime(2026, 8),
      accountId: 'cash',
    ),
  ];

  group('Totales de período', () {
    test('suma ingresos y gastos e ignora transferencias', () {
      final totals = FinancePeriodTotals.fromTransactions([
        ...julyTransactions.where((t) => t.date.month == 7),
        transaction(
          id: 'transfer-1',
          type: FinanceTransactionType.transfer,
          amount: 100000,
          date: DateTime(2026, 7, 16, 11),
        ),
      ]);

      expect(totals.income, 400000);
      expect(totals.expense, 1080800);
      expect(totals.balance, -680800);
    });

    test('agrupa por día descendente y ordena cada día por hora', () {
      final groups = financeGroupByDay(
        julyTransactions.where((t) => t.date.month == 7),
      );

      expect(groups.map((group) => group.day), [
        DateTime(2026, 7, 16),
        DateTime(2026, 7, 15),
      ]);
      expect(groups.first.transactions.map((t) => t.id), [
        'expense-1',
        'income-1',
      ]);
      expect(groups.first.totals.income, 400000);
      expect(groups.first.totals.expense, 932000);
      expect(groups.first.totals.balance, -532000);
    });
  });

  group('Matriz del calendario', () {
    test('julio de 2026 empieza miércoles y completa 7 columnas', () {
      final cells = financeCalendarCells(year: 2026, month: 7);

      expect(cells.length, 35);
      expect(cells.length % 7, 0);
      expect(cells.take(3), everyElement(isNull));
      expect(cells[3], DateTime(2026, 7, 1));
      expect(cells[33], DateTime(2026, 7, 31));
      expect(cells.last, isNull);
    });

    test('febrero de 2026 empieza domingo sin huecos iniciales', () {
      final cells = financeCalendarCells(year: 2026, month: 2);

      expect(cells.first, DateTime(2026, 2, 1));
      expect(cells.length, 28);
      expect(cells.last, DateTime(2026, 2, 28));
    });
  });

  group('Semanas del mes', () {
    test('julio se divide en semanas domingo-sábado descendentes', () {
      final weeks = financeWeeksOfMonth(
        year: 2026,
        month: 7,
        transactions: julyTransactions,
      );

      expect(weeks.length, 5);
      expect(weeks.first.rangeLabel, '26.07 ~ 01.08');
      expect(weeks.last.rangeLabel, '28.06 ~ 04.07');

      final middleWeek = weeks.firstWhere(
        (week) => week.rangeLabel == '12.07 ~ 18.07',
      );
      expect(middleWeek.totals.income, 400000);
      expect(middleWeek.totals.expense, 1080800);
      expect(middleWeek.totals.balance, -680800);

      // El movimiento del 1 de agosto no se duplica en la última semana
      // de julio; pertenece al acordeón de agosto.
      final lastWeek = weeks.first;
      expect(lastWeek.transactions, isEmpty);
      expect(
        weeks.fold<double>(0, (sum, week) => sum + week.totals.income),
        400000,
      );
      expect(
        weeks.fold<double>(0, (sum, week) => sum + week.totals.expense),
        1080800,
      );
    });
  });

  group('Resumen anual', () {
    test('devuelve diciembre a enero con totales por mes', () {
      final months = financeMonthsOfYear(
        year: 2026,
        transactions: julyTransactions,
      );

      expect(months.length, 12);
      expect(months.first.month, 12);
      expect(months.last.month, 1);

      final july = months.firstWhere((month) => month.month == 7);
      expect(july.totals.income, 400000);
      expect(july.totals.expense, 1080800);
      expect(july.weeks.length, 5);

      final august = months.firstWhere((month) => month.month == 8);
      expect(august.totals.expense, 5000);
    });
  });

  test('etiquetas en español para día, mes y rango semanal', () {
    final date = DateTime(2026, 7, 16);

    expect(financeWeekdayLabel(date), 'jue');
    expect(financeMonthYearLabel(date), 'jul 2026');
    expect(financeDayMonthLabel(date), '07.2026');
    expect(financeLongDateLabel(date), 'jue 16 jul 2026');
    expect(
      financeWeekRangeLabel(DateTime(2026, 7, 26), DateTime(2026, 8, 1)),
      '26.07 ~ 01.08',
    );
  });
}
