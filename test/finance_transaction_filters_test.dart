import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';
import 'package:slay_flutter/features/finance/presentation/widgets/transaction_filter_sheet.dart';

void main() {
  final updatedAt = DateTime(2026, 7, 16, 12);

  FinanceTransaction transaction({
    required String id,
    required FinanceTransactionType type,
    required double amount,
    required DateTime date,
    String accountId = 'cash',
    String? toAccountId,
    String? categoryId = 'other',
  }) {
    return FinanceTransaction(
      id: id,
      type: type,
      amount: amount,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      date: date,
      updatedAt: updatedAt,
    );
  }

  final expense = transaction(
    id: 'expense',
    type: FinanceTransactionType.expense,
    amount: 1000,
    date: DateTime(2026, 7, 16, 23, 59),
  );
  final transfer = transaction(
    id: 'transfer',
    type: FinanceTransactionType.transfer,
    amount: 2000,
    date: DateTime(2026, 7, 17),
    toAccountId: 'bank',
    categoryId: null,
  );

  test('el filtro vacío acepta cualquier movimiento', () {
    expect(FinanceTransactionFilters.empty.isActive, isFalse);
    expect(FinanceTransactionFilters.empty.matches(expense), isTrue);
    expect(FinanceTransactionFilters.empty.matches(transfer), isTrue);
  });

  test('la cuenta coincide con el origen y con el destino', () {
    const destination = FinanceTransactionFilters(accountId: 'bank');

    expect(destination.matches(transfer), isTrue);
    expect(destination.matches(expense), isFalse);
  });

  test('el rango de fechas incluye el día final completo', () {
    final sameDay = FinanceTransactionFilters(
      from: DateTime(2026, 7, 16),
      to: DateTime(2026, 7, 16),
    );

    expect(sameDay.matches(expense), isTrue);
    expect(sameDay.matches(transfer), isFalse);
    expect(sameDay.hasDateRange, isTrue);
    expect(sameDay.activeCount, 1);
  });

  test('cuenta, categoría y rango suman filtros activos', () {
    final filters = FinanceTransactionFilters(
      accountId: 'cash',
      categoryId: 'other',
      from: DateTime(2026, 7, 1),
      to: DateTime(2026, 7, 31),
    );

    expect(filters.activeCount, 3);
    expect(filters.isActive, isTrue);
    expect(filters.dateRange?.start, DateTime(2026, 7, 1));
    expect(filters.dateRange?.end, DateTime(2026, 7, 31));
    expect(filters.matches(expense), isTrue);
    expect(filters.matches(transfer), isFalse);
  });
}
