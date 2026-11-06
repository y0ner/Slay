import 'package:drift/drift.dart' show Value;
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

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  FinanceAccountRepository accountsFor(String? Function() userId) =>
      FinanceAccountRepository(db, userId: userId);
  FinanceCategoryRepository categoriesFor(String? Function() userId) =>
      FinanceCategoryRepository(db, userId: userId);
  FinanceTransactionRepository transactionsFor(String? Function() userId) =>
      FinanceTransactionRepository(db, userId: userId);

  group('Aislamiento multi-cuenta', () {
    test('cada usuario ve solo sus cuentas, categorías y movimientos', () async {
      final accountsA = accountsFor(() => 'user-a');
      final accountsB = accountsFor(() => 'user-b');
      final categoriesA = categoriesFor(() => 'user-a');
      final categoriesB = categoriesFor(() => 'user-b');
      final transactionsA = transactionsFor(() => 'user-a');
      final transactionsB = transactionsFor(() => 'user-b');

      final cash = await accountsA.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 100000,
      );
      final customCategory = await categoriesA.createCategory(
        name: 'Solo de A',
        type: FinanceCategoryType.expense,
      );
      await transactionsA.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 25000,
        accountId: cash.id,
        categoryId: customCategory.id,
        date: DateTime(2026, 7, 16),
      );

      expect((await accountsA.getAccounts()).length, 1);
      expect(await accountsB.getAccounts(), isEmpty);
      expect(await transactionsB.getTransactions(), isEmpty);
      expect(await accountsB.getById(cash.id), isNull);
      expect(await transactionsB.getById(customCategory.id), isNull);

      final categoriesSeenByB = await categoriesB.getCategories();
      expect(categoriesSeenByB, isNotEmpty); // B siembra las suyas
      expect(
        categoriesSeenByB.any((category) => category.id == customCategory.id),
        isFalse,
      );
    });

    test('no se puede usar la cuenta de otro usuario en un movimiento', () async {
      final accountsA = accountsFor(() => 'user-a');
      final transactionsB = transactionsFor(() => 'user-b');

      final cash = await accountsA.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
      );

      expect(
        () => transactionsB.createTransaction(
          type: FinanceTransactionType.expense,
          amount: 1000,
          accountId: cash.id,
          categoryId: 'cualquiera',
          date: DateTime(2026, 7, 16),
        ),
        throwsA(isA<FinanceValidationException>()),
      );
    });

    test('dos usuarios comparten ids sembrados sin pisarse', () async {
      final accountsA = accountsFor(() => 'user-a');
      final accountsB = accountsFor(() => 'user-b');

      await accountsA.ensureSeeded();
      await accountsB.ensureSeeded();

      expect((await accountsA.getAccounts()).length, 3);
      expect((await accountsB.getAccounts()).length, 3);
      // Los ids fijos de los seeds conviven porque la PK es (id, user_id).
      expect((await db.select(db.financeAccounts).get()).length, 6);
    });

    test('las filas heredadas sin dueño se adoptan al primer usuario', () async {
      await db
          .into(db.financeAccounts)
          .insert(
            FinanceAccountsCompanion.insert(
              id: 'legacy-account',
              name: 'Cuenta vieja',
              type: 'cash',
              updatedAt: DateTime(2026, 1, 1),
            ),
          );

      final accountsA = accountsFor(() => 'user-a');
      final adopted = await accountsA.getAccounts();
      expect(adopted.length, 1);
      expect(adopted.single.name, 'Cuenta vieja');

      final row = await (db.select(
        db.financeAccounts,
      )..where((t) => t.id.equals('legacy-account'))).getSingle();
      expect(row.userId, 'user-a');

      final accountsB = accountsFor(() => 'user-b');
      expect(await accountsB.getAccounts(), isEmpty);
    });
  });

  group('Purga local al cerrar sesión', () {
    test('clearFinanceData borra datos, snapshots y operaciones de Finanzas',
        () async {
      final accountsA = accountsFor(() => 'user-a');
      final categoriesA = categoriesFor(() => 'user-a');
      final transactionsA = transactionsFor(() => 'user-a');

      final cash = await accountsA.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 50000,
      );
      final categories = await categoriesA.getCategories(
        type: FinanceCategoryType.expense,
      );
      await transactionsA.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 1000,
        accountId: cash.id,
        categoryId: categories.first.id,
        date: DateTime(2026, 7, 16),
      );

      await db
          .into(db.financeSyncSnapshots)
          .insert(
            FinanceSyncSnapshotsCompanion.insert(
              targetTable: 'finance_accounts',
              entityId: cash.id,
              syncedAt: DateTime(2026, 7, 16),
              userId: const Value('user-a'),
            ),
          );

      await db.enqueueOp(
        PendingOpsCompanion.insert(
          op: 'create',
          targetTable: 'finance_transactions',
          payload: '{}',
          createdAt: DateTime(2026, 7, 16),
        ),
      );
      await db.enqueueOp(
        PendingOpsCompanion.insert(
          op: 'create',
          targetTable: 'tasks',
          payload: '{}',
          createdAt: DateTime(2026, 7, 16),
        ),
      );

      expect(await db.select(db.financeAccounts).get(), isNotEmpty);

      await db.clearFinanceData();

      expect(await db.select(db.financeAccounts).get(), isEmpty);
      expect(await db.select(db.financeCategories).get(), isEmpty);
      expect(await db.select(db.financeTransactions).get(), isEmpty);
      expect(await db.select(db.financeSyncSnapshots).get(), isEmpty);

      final pending = await db.allPendingOps();
      expect(pending.length, 1);
      expect(pending.single.targetTable, 'tasks');
    });

    test('tras la purga, el siguiente usuario arranca sin datos del anterior',
        () async {
      final accountsA = accountsFor(() => 'user-a');
      await accountsA.createAccount(
        name: 'Solo de A',
        type: FinanceAccountType.account,
        initialBalance: 9000,
      );

      await db.clearFinanceData();

      final accountsB = accountsFor(() => 'user-b');
      expect(await accountsB.getAccounts(), isEmpty);
      // Y puede sembrar sus propias cuentas sin chocar con las de A.
      await accountsB.ensureSeeded();
      final seeded = await accountsB.getAccounts();
      expect(seeded.length, 3);
      expect(
        seeded.every((account) => account.name != 'Solo de A'),
        isTrue,
      );
    });
  });
}
