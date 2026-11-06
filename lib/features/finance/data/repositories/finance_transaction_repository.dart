import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/local/app_database.dart';
import '../../domain/finance_balance.dart';
import '../../domain/finance_transaction.dart';
import '../../domain/money.dart';
import '../finance_scope.dart';
import '../sync/finance_sync_queue.dart';
import '../sync/finance_sync_service.dart';
import 'finance_exceptions.dart';

/// Acceso local (Drift) a los movimientos financieros.
///
/// Toda alta/edición/borrado se hace dentro de una transacción de SQLite
/// y termina recalculando el saldo de TODAS las cuentas afectadas. Así el
/// saldo materializado de `finance_accounts` nunca se desincroniza del
/// histórico de movimientos, incluso si una edición mueve el gasto de una
/// cuenta a otra.
class FinanceTransactionRepository {
  FinanceTransactionRepository(
    this._db, {
    FinanceSyncQueue? sync,
    FinanceUserIdResolver? userId,
  }) : _sync = sync,
       _scope = FinanceLocalScope(userId);

  final AppDatabase _db;
  final FinanceSyncQueue? _sync;
  final FinanceLocalScope _scope;

  Future<String?> _uid() => _scope.resolve(_db);

  Future<String> _writableUid() async => await _uid() ?? '';

  static final Uuid _uuid = Uuid();

  Stream<List<FinanceTransaction>> watchTransactions({
    DateTime? from,
    DateTime? toExclusive,
    FinanceTransactionType? type,
    String? accountId,
    String? categoryId,
  }) async* {
    final uid = await _uid();
    yield* _query(
      uid,
      from: from,
      toExclusive: toExclusive,
      type: type,
      accountId: accountId,
      categoryId: categoryId,
    ).watch().map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  Future<List<FinanceTransaction>> getTransactions({
    DateTime? from,
    DateTime? toExclusive,
    FinanceTransactionType? type,
    String? accountId,
    String? categoryId,
  }) async {
    final uid = await _uid();
    final rows = await _query(
      uid,
      from: from,
      toExclusive: toExclusive,
      type: type,
      accountId: accountId,
      categoryId: categoryId,
    ).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  Future<FinanceTransaction?> getById(String id) async {
    final uid = await _uid();
    final query = _db.select(_db.financeTransactions)
      ..where((t) => t.id.equals(id));
    if (uid != null) query.where((t) => t.userId.equals(uid));
    final row = await query.getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Future<FinanceTransaction> createTransaction({
    required FinanceTransactionType type,
    required double amount,
    required String accountId,
    required DateTime date,
    double fee = 0,
    String? toAccountId,
    String? categoryId,
    String? note,
    String? description,
    String? tag,
    String? imagePath,
    bool isFavorite = false,
  }) async {
    final uid = await _writableUid();
    final validated = await _validate(
      uid: uid.isEmpty ? null : uid,
      type: type,
      amount: amount,
      fee: fee,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      date: date,
      note: note,
      description: description,
      tag: tag,
      imagePath: imagePath,
      isFavorite: isFavorite,
    );

    final id = _uuid.v4();
    final now = DateTime.now();

    await _db.transaction(() async {
      await _db
          .into(_db.financeTransactions)
          .insert(
            FinanceTransactionsCompanion.insert(
              id: id,
              userId: Value(uid),
              type: validated.type.name,
              amount: validated.amount,
              accountId: validated.accountId,
              date: validated.date,
              updatedAt: now,
              fee: Value(validated.fee),
              categoryId: Value(validated.categoryId),
              toAccountId: Value(validated.toAccountId),
              note: Value(validated.note),
              description: Value(validated.description),
              tag: Value(validated.tag),
              imagePath: Value(validated.imagePath),
              isFavorite: Value(validated.isFavorite),
            ),
          );
      await _recalculateBalances({
        validated.accountId,
        if (validated.toAccountId != null) validated.toAccountId!,
      }, uid.isEmpty ? null : uid);
    });

    final created = await getById(id);
    if (created == null) {
      throw const FinanceValidationException(
        'No se pudo guardar la transacción.',
      );
    }
    await _enqueue('create', _payload(created));
    await _enqueueAccountUpdates({
      created.accountId,
      if (created.toAccountId != null) created.toAccountId!,
    }, uid.isEmpty ? null : uid);
    return created;
  }

  /// Reemplaza el movimiento completo (mismo id). Recibe todos los campos
  /// editables para que el formulario no dependa de lecturas parciales.
  Future<FinanceTransaction> updateTransaction({
    required String id,
    required FinanceTransactionType type,
    required double amount,
    required String accountId,
    required DateTime date,
    double fee = 0,
    String? toAccountId,
    String? categoryId,
    String? note,
    String? description,
    String? tag,
    String? imagePath,
    bool? isFavorite,
  }) async {
    final existing = await getById(id);
    if (existing == null) {
      throw FinanceValidationException('No existe la transacción $id.');
    }

    final uid = await _writableUid();
    final validated = await _validate(
      uid: uid.isEmpty ? null : uid,
      type: type,
      amount: amount,
      fee: fee,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      date: date,
      note: note,
      description: description,
      tag: tag,
      imagePath: imagePath,
      isFavorite: isFavorite ?? existing.isFavorite,
    );

    await _db.transaction(() async {
      await (_db.update(
        _db.financeTransactions,
      )..where((t) => t.id.equals(id))).write(
        FinanceTransactionsCompanion(
          type: Value(validated.type.name),
          amount: Value(validated.amount),
          fee: Value(validated.fee),
          categoryId: Value(validated.categoryId),
          accountId: Value(validated.accountId),
          toAccountId: Value(validated.toAccountId),
          date: Value(validated.date),
          note: Value(validated.note),
          description: Value(validated.description),
          tag: Value(validated.tag),
          imagePath: Value(validated.imagePath),
          isFavorite: Value(validated.isFavorite),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await _recalculateBalances({
        existing.accountId,
        if (existing.toAccountId != null) existing.toAccountId!,
        validated.accountId,
        if (validated.toAccountId != null) validated.toAccountId!,
      }, uid.isEmpty ? null : uid);
    });

    final updated = await getById(id);
    if (updated == null) {
      throw FinanceValidationException('No existe la transacción $id.');
    }
    await _enqueue('update', _payload(updated));
    await _enqueueAccountUpdates({
      existing.accountId,
      if (existing.toAccountId != null) existing.toAccountId!,
      updated.accountId,
      if (updated.toAccountId != null) updated.toAccountId!,
    }, uid.isEmpty ? null : uid);
    return updated;
  }

  Future<void> deleteTransaction(String id) async {
    final existing = await getById(id);
    if (existing == null) return;

    final uid = await _uid();
    await _db.transaction(() async {
      final deleteQuery = _db.delete(_db.financeTransactions)
        ..where((t) => t.id.equals(id));
      if (uid != null) deleteQuery.where((t) => t.userId.equals(uid));
      await deleteQuery.go();
      await _recalculateBalances({
        existing.accountId,
        if (existing.toAccountId != null) existing.toAccountId!,
      }, uid);
    });
    await _enqueue('delete', {'id': id});
    await _enqueueAccountUpdates({
      existing.accountId,
      if (existing.toAccountId != null) existing.toAccountId!,
    }, uid);
  }

  Future<void> setFavorite(String id, bool isFavorite) async {
    final uid = await _uid();
    final now = DateTime.now();
    final updateQuery = _db.update(_db.financeTransactions)
      ..where((t) => t.id.equals(id));
    if (uid != null) updateQuery.where((t) => t.userId.equals(uid));
    await updateQuery.write(
      FinanceTransactionsCompanion(
        isFavorite: Value(isFavorite),
        updatedAt: Value(now),
      ),
    );
    await _enqueue('update', {
      'id': id,
      'is_favorite': isFavorite,
      'updated_at': now.toUtc().toIso8601String(),
    });
  }

  Selectable<FinanceTransactionRow> _query(
    String? uid, {
    DateTime? from,
    DateTime? toExclusive,
    FinanceTransactionType? type,
    String? accountId,
    String? categoryId,
  }) {
    final query = _db.select(_db.financeTransactions)
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.updatedAt),
      ]);
    if (uid != null) {
      query.where((t) => t.userId.equals(uid));
    }
    if (from != null) {
      query.where((t) => t.date.isBiggerOrEqualValue(from));
    }
    if (toExclusive != null) {
      query.where((t) => t.date.isSmallerThanValue(toExclusive));
    }
    if (type != null) {
      query.where((t) => t.type.equals(type.name));
    }
    if (accountId != null) {
      query.where(
        (t) => t.accountId.equals(accountId) | t.toAccountId.equals(accountId),
      );
    }
    if (categoryId != null) {
      query.where((t) => t.categoryId.equals(categoryId));
    }
    return query;
  }

  Future<_ValidatedTransaction> _validate({
    required String? uid,
    required FinanceTransactionType type,
    required double amount,
    required double fee,
    required String accountId,
    required DateTime date,
    required bool isFavorite,
    String? toAccountId,
    String? categoryId,
    String? note,
    String? description,
    String? tag,
    String? imagePath,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw const FinanceValidationException(
        'El importe debe ser mayor que cero.',
      );
    }
    if (!fee.isFinite || fee < 0) {
      throw const FinanceValidationException(
        'La comisión no puede ser negativa.',
      );
    }
    if (type != FinanceTransactionType.transfer && fee != 0) {
      throw const FinanceValidationException(
        'Solo las transferencias admiten comisión.',
      );
    }

    final cleanAccountId = accountId.trim();
    if (cleanAccountId.isEmpty) {
      throw const FinanceValidationException('Debes seleccionar una cuenta.');
    }
    if (await _accountRow(cleanAccountId, uid) == null) {
      throw const FinanceValidationException(
        'La cuenta seleccionada no existe.',
      );
    }

    final cleanToAccountId = _cleanOptional(toAccountId);
    final cleanCategoryId = _cleanOptional(categoryId);

    if (type == FinanceTransactionType.transfer) {
      if (cleanToAccountId == null) {
        throw const FinanceValidationException(
          'Debes seleccionar la cuenta destino.',
        );
      }
      if (cleanToAccountId == cleanAccountId) {
        throw const FinanceValidationException(
          'La cuenta origen y destino deben ser diferentes.',
        );
      }
      if (await _accountRow(cleanToAccountId, uid) == null) {
        throw const FinanceValidationException('La cuenta destino no existe.');
      }
      if (cleanCategoryId != null) {
        throw const FinanceValidationException(
          'Una transferencia no lleva categoría.',
        );
      }
    } else {
      if (cleanToAccountId != null) {
        throw const FinanceValidationException(
          'Solo las transferencias tienen cuenta destino.',
        );
      }
      if (cleanCategoryId == null) {
        throw const FinanceValidationException(
          'Debes seleccionar una categoría.',
        );
      }
      final categoryQuery = _db.select(_db.financeCategories)
        ..where((t) => t.id.equals(cleanCategoryId));
      if (uid != null) {
        categoryQuery.where((t) => t.userId.equals(uid));
      }
      final category = await categoryQuery.getSingleOrNull();
      if (category == null) {
        throw const FinanceValidationException(
          'La categoría seleccionada no existe.',
        );
      }
      if (category.type != type.name) {
        throw const FinanceValidationException(
          'La categoría no corresponde al tipo de movimiento.',
        );
      }
    }

    return _ValidatedTransaction(
      type: type,
      amount: roundMoney(amount),
      fee: roundMoney(fee),
      categoryId: type == FinanceTransactionType.transfer
          ? null
          : cleanCategoryId,
      accountId: cleanAccountId,
      toAccountId: cleanToAccountId,
      date: date,
      note: _cleanOptional(note),
      description: _cleanOptional(description),
      tag: _cleanOptional(tag),
      imagePath: _cleanOptional(imagePath),
      isFavorite: isFavorite,
    );
  }

  Future<FinanceAccountRow?> _accountRow(String id, String? uid) {
    final query = _db.select(_db.financeAccounts)
      ..where((t) => t.id.equals(id));
    if (uid != null) query.where((t) => t.userId.equals(uid));
    return query.getSingleOrNull();
  }

  /// Recalcula `currentBalance` desde el saldo inicial + movimientos.
  /// Se llama SIEMPRE dentro de la transacción de SQLite que mutó los
  /// movimientos, para que saldo e histórico sean atómicos.
  Future<void> _recalculateBalances(
    Set<String> accountIds,
    String? uid,
  ) async {
    for (final accountId in accountIds) {
      final account = await _accountRow(accountId, uid);
      if (account == null) continue;

      final rowsQuery = _db.select(_db.financeTransactions)
        ..where(
          (t) =>
              t.accountId.equals(accountId) |
              t.toAccountId.equals(accountId),
        );
      if (uid != null) {
        rowsQuery.where((t) => t.userId.equals(uid));
      }
      final rows = await rowsQuery.get();
      final transactions = rows.map(_toDomain).toList(growable: false);
      final balance = computeAccountBalance(
        accountId: accountId,
        initialBalance: account.initialBalance,
        transactions: transactions,
      );

      final updateQuery = _db.update(_db.financeAccounts)
        ..where((t) => t.id.equals(accountId));
      if (uid != null) updateQuery.where((t) => t.userId.equals(uid));
      await updateQuery.write(
        FinanceAccountsCompanion(
          currentBalance: Value(balance),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }
  }

  FinanceTransaction _toDomain(FinanceTransactionRow row) => FinanceTransaction(
    id: row.id,
    type: FinanceTransactionType.fromWire(row.type),
    amount: row.amount,
    fee: row.fee,
    categoryId: row.categoryId,
    accountId: row.accountId,
    toAccountId: row.toAccountId,
    date: row.date,
    note: row.note,
    description: row.description,
    tag: row.tag,
    imagePath: row.imagePath,
    isFavorite: row.isFavorite,
    updatedAt: row.updatedAt,
  );

  Map<String, dynamic> _payload(FinanceTransaction transaction) => {
    'id': transaction.id,
    'type': transaction.type.name,
    'amount': transaction.amount,
    'fee': transaction.fee,
    'category_id': transaction.categoryId,
    'account_id': transaction.accountId,
    'to_account_id': transaction.toAccountId,
    'date': transaction.date.toUtc().toIso8601String(),
    'note': transaction.note,
    'description': transaction.description,
    'tag': transaction.tag,
    'image_path': transaction.imagePath,
    'is_favorite': transaction.isFavorite,
    'updated_at': transaction.updatedAt.toUtc().toIso8601String(),
  };

  Future<void> _enqueue(
    String op,
    Map<String, dynamic> payload, {
    String tableName = 'finance_transactions',
  }) async {
    final queue = _sync;
    if (queue == null) return;
    try {
      await queue.enqueue(op: op, tableName: tableName, payload: payload);
    } catch (error) {
      debugPrint('FinanceTransactionRepository sync: $error');
    }
  }

  /// Los saldos de las cuentas son materializados; cuando cambia un
  /// movimiento hay que empujar también las cuentas afectadas para que
  /// otro dispositivo no vea un saldo viejo antes del siguiente pull.
  Future<void> _enqueueAccountUpdates(
    Set<String> accountIds,
    String? uid,
  ) async {
    final queue = _sync;
    if (queue == null || accountIds.isEmpty) return;
    for (final accountId in accountIds) {
      final account = await _accountRow(accountId, uid);
      if (account == null) continue;
      await _enqueue('update', {
        'id': account.id,
        'name': account.name,
        'type': account.type,
        'initial_balance': account.initialBalance,
        'current_balance': account.currentBalance,
        'is_hidden': account.isHidden,
        'sort_order': account.sortOrder,
        'updated_at': account.updatedAt.toUtc().toIso8601String(),
      }, tableName: 'finance_accounts');
    }
  }

  static String? _cleanOptional(String? value) {
    final clean = value?.trim();
    return (clean == null || clean.isEmpty) ? null : clean;
  }
}

class _ValidatedTransaction {
  const _ValidatedTransaction({
    required this.type,
    required this.amount,
    required this.fee,
    required this.categoryId,
    required this.accountId,
    required this.toAccountId,
    required this.date,
    required this.note,
    required this.description,
    required this.tag,
    required this.imagePath,
    required this.isFavorite,
  });

  final FinanceTransactionType type;
  final double amount;
  final double fee;
  final String? categoryId;
  final String accountId;
  final String? toAccountId;
  final DateTime date;
  final String? note;
  final String? description;
  final String? tag;
  final String? imagePath;
  final bool isFavorite;
}

final financeTransactionRepositoryProvider =
    Provider<FinanceTransactionRepository>((ref) {
      return FinanceTransactionRepository(
        ref.watch(appDatabaseProvider),
        sync: ref.watch(financeSyncServiceProvider),
        userId: financeCurrentUserId,
      );
    });
