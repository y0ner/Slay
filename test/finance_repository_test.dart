import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_account_repository.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_category_repository.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_exceptions.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_transaction_repository.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';

void main() {
  late AppDatabase db;
  late FinanceAccountRepository accounts;
  late FinanceCategoryRepository categories;
  late FinanceTransactionRepository transactions;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    accounts = FinanceAccountRepository(db);
    categories = FinanceCategoryRepository(db);
    transactions = FinanceTransactionRepository(db);
    await categories.ensureSeeded();
  });

  tearDown(() async {
    await db.close();
  });

  Future<FinanceCategory> categoryOf(FinanceCategoryType type) async {
    final list = await categories.getCategories(type: type);
    return list.firstWhere((c) => c.name == 'Other');
  }

  group('Saldos de cuenta', () {
    test('un gasto resta el saldo de la cuenta', () async {
      final account = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 100000,
      );
      final category = await categoryOf(FinanceCategoryType.expense);

      final transaction = await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 27000,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 7, 16, 10, 30),
        note: 'Temu',
      );

      expect(transaction.type, FinanceTransactionType.expense);
      expect(transaction.amount, 27000);
      expect(transaction.note, 'Temu');

      final updated = await accounts.getById(account.id);
      expect(updated, isNotNull);
      expect(updated!.currentBalance, closeTo(73000, 0.001));
    });

    test('un ingreso suma el saldo de la cuenta', () async {
      final account = await accounts.createAccount(
        name: 'Accounts',
        type: FinanceAccountType.account,
        initialBalance: 100000,
      );
      final category = await categoryOf(FinanceCategoryType.income);

      await transactions.createTransaction(
        type: FinanceTransactionType.income,
        amount: 425500,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 7, 16, 7, 0),
      );

      final updated = await accounts.getById(account.id);
      expect(updated!.currentBalance, closeTo(525500, 0.001));
    });

    test('una transferencia resta del origen y suma en el destino', () async {
      final origin = await accounts.createAccount(
        name: 'Accounts',
        type: FinanceAccountType.account,
        initialBalance: 200000,
      );
      final destination = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
      );

      await transactions.createTransaction(
        type: FinanceTransactionType.transfer,
        amount: 50000,
        fee: 2000,
        accountId: origin.id,
        toAccountId: destination.id,
        date: DateTime(2026, 7, 16, 12),
      );

      final updatedOrigin = await accounts.getById(origin.id);
      final updatedDestination = await accounts.getById(destination.id);
      // La comisión la paga la cuenta origen.
      expect(updatedOrigin!.currentBalance, closeTo(148000, 0.001));
      expect(updatedDestination!.currentBalance, closeTo(50000, 0.001));
    });

    test('borrar el gasto devuelve el saldo a la cuenta', () async {
      final account = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 100000,
      );
      final category = await categoryOf(FinanceCategoryType.expense);
      final transaction = await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 30000,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 7, 16),
      );

      await transactions.deleteTransaction(transaction.id);

      final updated = await accounts.getById(account.id);
      expect(updated!.currentBalance, closeTo(100000, 0.001));
      expect(await transactions.getById(transaction.id), isNull);
    });

    test(
      'editar el gasto lo mueve a la otra cuenta y recalcula ambas',
      () async {
        final cash = await accounts.createAccount(
          name: 'Cash',
          type: FinanceAccountType.cash,
          initialBalance: 100000,
        );
        final bank = await accounts.createAccount(
          name: 'Bancolombia',
          type: FinanceAccountType.account,
          initialBalance: 50000,
        );
        final category = await categoryOf(FinanceCategoryType.expense);
        final transaction = await transactions.createTransaction(
          type: FinanceTransactionType.expense,
          amount: 10000,
          accountId: cash.id,
          categoryId: category.id,
          date: DateTime(2026, 7, 16),
        );

        await transactions.updateTransaction(
          id: transaction.id,
          type: FinanceTransactionType.expense,
          amount: 10000,
          accountId: bank.id,
          categoryId: category.id,
          date: DateTime(2026, 7, 16),
        );

        expect((await accounts.getById(cash.id))!.currentBalance, 100000);
        expect((await accounts.getById(bank.id))!.currentBalance, 40000);
      },
    );
  });

  group('Gestión de cuentas', () {
    test('ocultar una cuenta la saca de visibles sin borrarla', () async {
      final account = await accounts.createAccount(
        name: 'Cuenta inactiva',
        type: FinanceAccountType.account,
      );

      await accounts.setHidden(account.id, true);

      expect(await accounts.getAccounts(), isEmpty);
      final all = await accounts.getAccounts(includeHidden: true);
      expect(all.single.id, account.id);
      expect(all.single.isHidden, isTrue);

      await accounts.setHidden(account.id, false);
      expect((await accounts.getAccounts()).single.id, account.id);
    });

    test('reordena las cuentas según los ids recibidos', () async {
      final cash = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
      );
      final bank = await accounts.createAccount(
        name: 'Banco',
        type: FinanceAccountType.account,
      );
      final card = await accounts.createAccount(
        name: 'Tarjeta',
        type: FinanceAccountType.card,
      );

      await accounts.reorder([card.id, cash.id, bank.id]);

      final ordered = await accounts.getAccounts();
      expect(ordered.map((account) => account.id).toList(), [
        card.id,
        cash.id,
        bank.id,
      ]);
    });

    test('cambiar el saldo inicial conserva los movimientos', () async {
      final account = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 100000,
      );
      final category = await categoryOf(FinanceCategoryType.expense);
      await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 20000,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 7, 16),
      );

      final updated = await accounts.updateAccount(
        account.id,
        initialBalance: 150000,
      );

      expect(updated.initialBalance, 150000);
      expect(updated.currentBalance, 130000);
      expect(
        (await transactions.getTransactions(accountId: account.id)).length,
        1,
      );
    });
  });

  group('Validaciones', () {
    test('rechaza una transferencia a la misma cuenta', () async {
      final account = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 1000,
      );

      expect(
        () => transactions.createTransaction(
          type: FinanceTransactionType.transfer,
          amount: 100,
          accountId: account.id,
          toAccountId: account.id,
          date: DateTime(2026, 7, 16),
        ),
        throwsA(isA<FinanceValidationException>()),
      );
    });

    test('rechaza una categoría de ingreso en un gasto', () async {
      final account = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 1000,
      );
      final incomeCategory = await categoryOf(FinanceCategoryType.income);

      expect(
        () => transactions.createTransaction(
          type: FinanceTransactionType.expense,
          amount: 100,
          accountId: account.id,
          categoryId: incomeCategory.id,
          date: DateTime(2026, 7, 16),
        ),
        throwsA(isA<FinanceValidationException>()),
      );
    });

    test('no deja borrar una cuenta con movimientos', () async {
      final account = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 1000,
      );
      final category = await categoryOf(FinanceCategoryType.expense);
      await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 100,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 7, 16),
      );

      expect(
        () => accounts.deleteAccount(account.id),
        throwsA(isA<FinanceEntityInUseException>()),
      );
    });
  });

  group('Siembra de categorías', () {
    test('crea las 25 categorías de los screenshots sin duplicarlas', () async {
      final seeded = await categories.getCategories();
      expect(seeded.length, 25);
      expect(
        seeded.where((c) => c.type == FinanceCategoryType.income).length,
        10,
      );
      expect(
        seeded.where((c) => c.type == FinanceCategoryType.expense).length,
        15,
      );
      expect(seeded.any((c) => c.name == 'Gasolina ⛽'), isTrue);
      expect(seeded.any((c) => c.name == 'Beca 🎓'), isTrue);
      expect(seeded.every((c) => c.color != null), isTrue);

      await categories.ensureSeeded();

      expect((await categories.getCategories()).length, 25);
    });
  });

  group('Consultas por período', () {
    test('filtra movimientos por rango de fechas', () async {
      final account = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 1000000,
      );
      final category = await categoryOf(FinanceCategoryType.expense);

      await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 1000,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 6, 30),
      );
      await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 2000,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 7, 1),
      );
      await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 3000,
        accountId: account.id,
        categoryId: category.id,
        date: DateTime(2026, 8, 1),
      );

      final july = await transactions.getTransactions(
        from: DateTime(2026, 7, 1),
        toExclusive: DateTime(2026, 8, 1),
      );

      expect(july.length, 1);
      expect(july.single.amount, 2000);
    });
  });
}
