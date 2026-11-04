import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_account_repository.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_category_repository.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_transaction_repository.dart';
import 'package:slay_flutter/features/finance/data/sync/finance_sync_queue.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';

void main() {
  late AppDatabase db;
  late _FakeQueue queue;
  late FinanceAccountRepository accounts;
  late FinanceCategoryRepository categories;
  late FinanceTransactionRepository transactions;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    queue = _FakeQueue();
    accounts = FinanceAccountRepository(db, sync: queue);
    categories = FinanceCategoryRepository(db, sync: queue);
    transactions = FinanceTransactionRepository(db, sync: queue);
  });

  tearDown(() async {
    await db.close();
  });

  test('cuentas: alta, edición, reorden y borrado se encolan', () async {
    final cash = await accounts.createAccount(
      name: 'Cash',
      type: FinanceAccountType.cash,
      initialBalance: 100000,
    );
    final bank = await accounts.createAccount(
      name: 'Banco',
      type: FinanceAccountType.account,
    );

    expect(queue.ops.length, 2);
    expect(queue.ops.every((op) => op.tableName == 'finance_accounts'), isTrue);
    expect(queue.ops.every((op) => op.op == 'create'), isTrue);
    expect(queue.ops.first.payload['name'], 'Cash');

    queue.ops.clear();
    await accounts.updateAccount(cash.id, name: 'Efectivo');
    final updated = queue.ops.single;
    expect(updated.op, 'update');
    expect(updated.payload['name'], 'Efectivo');

    queue.ops.clear();
    await accounts.reorder([bank.id, cash.id]);
    expect(queue.ops.length, 2);
    expect(queue.ops.map((op) => op.payload['sort_order']).toList(), [0, 1]);

    queue.ops.clear();
    await accounts.deleteAccount(cash.id);
    expect(queue.ops.single.op, 'delete');
    expect(queue.ops.single.payload, {'id': cash.id});
  });

  test('categorías: alta, edición y borrado se encolan', () async {
    final category = await categories.createCategory(
      name: 'Mascotas',
      type: FinanceCategoryType.expense,
      icon: '🐶',
      color: '#FA5252',
    );

    expect(queue.ops.single.tableName, 'finance_categories');
    expect(queue.ops.single.op, 'create');
    expect(queue.ops.single.payload['name'], 'Mascotas');

    queue.ops.clear();
    await categories.updateCategory(
      id: category.id,
      name: 'Mascotas y vet',
      icon: '🐾',
      color: '#FB923C',
    );
    expect(queue.ops.single.op, 'update');
    expect(queue.ops.single.payload['icon'], '🐾');

    queue.ops.clear();
    await categories.deleteCategory(category.id);
    expect(queue.ops.single.op, 'delete');
    expect(queue.ops.single.payload, {'id': category.id});
  });

  test(
    'movimientos: alta encola el movimiento y el saldo de la cuenta',
    () async {
      final cash = await accounts.createAccount(
        name: 'Cash',
        type: FinanceAccountType.cash,
        initialBalance: 100000,
      );
      final category = (await categories.getCategories(
        type: FinanceCategoryType.expense,
      )).first;
      queue.ops.clear();

      final transaction = await transactions.createTransaction(
        type: FinanceTransactionType.expense,
        amount: 25000,
        accountId: cash.id,
        categoryId: category.id,
        date: DateTime(2026, 7, 16),
        note: 'Mercado',
      );

      expect(queue.ops.length, 2);
      final transactionOp = queue.ops.singleWhere(
        (op) => op.tableName == 'finance_transactions',
      );
      expect(transactionOp.op, 'create');
      expect(transactionOp.payload['amount'], 25000);
      expect(transactionOp.payload['note'], 'Mercado');

      final accountOp = queue.ops.singleWhere(
        (op) => op.tableName == 'finance_accounts',
      );
      expect(accountOp.op, 'update');
      expect(accountOp.payload['current_balance'], 75000);

      queue.ops.clear();
      await transactions.setFavorite(transaction.id, true);
      expect(queue.ops.single.op, 'update');
      expect(queue.ops.single.payload['is_favorite'], isTrue);

      queue.ops.clear();
      await transactions.deleteTransaction(transaction.id);
      expect(
        queue.ops.where((op) => op.op == 'delete').single.tableName,
        'finance_transactions',
      );
      expect(
        queue.ops
            .where((op) => op.tableName == 'finance_accounts')
            .single
            .payload['current_balance'],
        100000,
      );
    },
  );
}

class _FakeQueue implements FinanceSyncQueue {
  final List<_QueuedOp> ops = [];

  @override
  Future<void> enqueue({
    required String op,
    required String tableName,
    required Map<String, dynamic> payload,
  }) async {
    ops.add(_QueuedOp(op: op, tableName: tableName, payload: payload));
  }
}

class _QueuedOp {
  const _QueuedOp({
    required this.op,
    required this.tableName,
    required this.payload,
  });

  final String op;
  final String tableName;
  final Map<String, dynamic> payload;
}
