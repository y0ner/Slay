import 'package:drift/drift.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/local/app_database.dart';
import '../../domain/finance_account.dart';
import '../../domain/money.dart';
import '../finance_scope.dart';
import '../sync/finance_sync_queue.dart';
import '../sync/finance_sync_service.dart';
import 'finance_exceptions.dart';

/// Acceso local (Drift) a las cuentas del módulo de Finanzas.
///
/// El saldo (`currentBalance`) nunca se edita "a mano" desde la UI: se
/// crea igual al saldo inicial y lo recalculan los repositorios de
/// transacciones cada vez que hay un movimiento.
class FinanceAccountRepository {
  FinanceAccountRepository(
    this._db, {
    FinanceSyncQueue? sync,
    FinanceUserIdResolver? userId,
  }) : _sync = sync,
       _scope = FinanceLocalScope(userId);

  final AppDatabase _db;
  final FinanceSyncQueue? _sync;
  final FinanceLocalScope _scope;

  Future<String?> _uid() => _scope.resolve(_db);

  /// `user_id` para escrituras. Sin sesión resoluble devuelve `''`, el
  /// mismo cubo heredado que usa la migración de esquema.
  Future<String> _writableUid() async => await _uid() ?? '';

  static final Uuid _uuid = Uuid();

  /// Crea las tres cuentas base (Efectivo, Banco, Tarjeta) la primera vez que
  /// el módulo abre la pestaña de Cuentas o el formulario. Es idempotente
  /// y solo actúa si la tabla está completamente vacía: si el usuario ya
  /// tiene cuentas (o las creó en la Capa 4), no se toca nada.
  Future<void> ensureSeeded() async {
    final uid = await _uid();

    final count = _db.financeAccounts.id.count();
    final countQuery = _db.selectOnly(_db.financeAccounts)
      ..addColumns([count]);
    if (uid != null) {
      countQuery.where(_db.financeAccounts.userId.equals(uid));
    }
    final row = await countQuery.getSingle();
    if ((row.read(count) ?? 0) > 0) return;

    // Fecha vieja a propósito: si la cuenta ya existe en Supabase, debe
    // ganar la versión remota. Con `DateTime.now()` un dispositivo nuevo
    // podía sobrescribir el nombre editado en otro dispositivo.
    final seedTimestamp = DateTime.utc(2000);
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.financeAccounts, [
        FinanceAccountsCompanion.insert(
          id: 'c3000000-0000-4000-8000-000000000001',
          userId: Value(uid ?? ''),
          name: 'Efectivo',
          type: FinanceAccountType.cash.name,
          sortOrder: const Value(0),
          updatedAt: seedTimestamp,
        ),
        FinanceAccountsCompanion.insert(
          id: 'c3000000-0000-4000-8000-000000000002',
          userId: Value(uid ?? ''),
          name: 'Banco',
          type: FinanceAccountType.account.name,
          sortOrder: const Value(1),
          updatedAt: seedTimestamp,
        ),
        FinanceAccountsCompanion.insert(
          id: 'c3000000-0000-4000-8000-000000000003',
          userId: Value(uid ?? ''),
          name: 'Tarjeta',
          type: FinanceAccountType.card.name,
          sortOrder: const Value(2),
          updatedAt: seedTimestamp,
        ),
      ]);
    });
  }

  Stream<List<FinanceAccount>> watchAccounts({
    bool includeHidden = false,
  }) async* {
    final uid = await _uid();
    yield* _query(
      uid,
      includeHidden: includeHidden,
    ).watch().map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  Future<List<FinanceAccount>> getAccounts({bool includeHidden = false}) async {
    final uid = await _uid();
    final rows = await _query(uid, includeHidden: includeHidden).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  Future<FinanceAccount?> getById(String id) async {
    final uid = await _uid();
    final query = _db.select(_db.financeAccounts)
      ..where((t) => t.id.equals(id));
    if (uid != null) query.where((t) => t.userId.equals(uid));
    final row = await query.getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Future<FinanceAccount> createAccount({
    required String name,
    required FinanceAccountType type,
    double initialBalance = 0,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const FinanceValidationException(
        'El nombre de la cuenta es obligatorio.',
      );
    }
    if (!initialBalance.isFinite) {
      throw const FinanceValidationException(
        'El saldo inicial de la cuenta no es válido.',
      );
    }

    final uid = await _writableUid();
    final balance = roundMoney(initialBalance);
    final now = DateTime.now();
    final id = _uuid.v4();
    final nextOrder = await _nextSortOrder(uid.isEmpty ? null : uid);

    await _db
        .into(_db.financeAccounts)
        .insert(
          FinanceAccountsCompanion.insert(
            id: id,
            userId: Value(uid),
            name: cleanName,
            type: type.name,
            initialBalance: Value(balance),
            currentBalance: Value(balance),
            sortOrder: Value(nextOrder),
            updatedAt: now,
          ),
        );

    final account = FinanceAccount(
      id: id,
      name: cleanName,
      type: type,
      initialBalance: balance,
      currentBalance: balance,
      sortOrder: nextOrder,
      updatedAt: now,
    );
    await _enqueue('create', _payload(account));
    return account;
  }

  /// Edita los datos de la cuenta. Si cambia el saldo inicial, el saldo
  /// actual se ajusta por la misma diferencia para conservar el efecto
  /// de los movimientos ya registrados.
  Future<FinanceAccount> updateAccount(
    String id, {
    String? name,
    FinanceAccountType? type,
    double? initialBalance,
    bool? isHidden,
    int? sortOrder,
  }) async {
    final existing = await getById(id);
    if (existing == null) {
      throw FinanceValidationException('No existe la cuenta $id.');
    }
    final uid = await _uid();

    final cleanName = name?.trim();
    if (cleanName != null && cleanName.isEmpty) {
      throw const FinanceValidationException(
        'El nombre de la cuenta es obligatorio.',
      );
    }
    if (initialBalance != null && !initialBalance.isFinite) {
      throw const FinanceValidationException(
        'El saldo inicial de la cuenta no es válido.',
      );
    }

    final newInitial = initialBalance == null
        ? existing.initialBalance
        : roundMoney(initialBalance);
    final newCurrent = roundMoney(
      existing.currentBalance - existing.initialBalance + newInitial,
    );

    final updateQuery = _db.update(_db.financeAccounts)
      ..where((t) => t.id.equals(id));
    if (uid != null) updateQuery.where((t) => t.userId.equals(uid));
    await updateQuery.write(
      FinanceAccountsCompanion(
        name: cleanName == null ? const Value.absent() : Value(cleanName),
        type: type == null ? const Value.absent() : Value(type.name),
        initialBalance: Value(newInitial),
        currentBalance: Value(newCurrent),
        isHidden: isHidden == null ? const Value.absent() : Value(isHidden),
        sortOrder: sortOrder == null ? const Value.absent() : Value(sortOrder),
        updatedAt: Value(DateTime.now()),
      ),
    );

    final updated = await getById(id);
    if (updated == null) {
      throw FinanceValidationException('No existe la cuenta $id.');
    }
    await _enqueue('update', _payload(updated));
    return updated;
  }

  Future<void> setHidden(String id, bool hidden) =>
      updateAccount(id, isHidden: hidden);

  /// Renumera `sortOrder` según el orden visual final (drag & drop).
  Future<void> reorder(List<String> orderedIds) async {
    if (orderedIds.isEmpty) return;
    final uid = await _uid();
    final now = DateTime.now();
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        final updateQuery = _db.update(_db.financeAccounts)
          ..where((t) => t.id.equals(orderedIds[i]));
        if (uid != null) updateQuery.where((t) => t.userId.equals(uid));
        await updateQuery.write(
          FinanceAccountsCompanion(sortOrder: Value(i), updatedAt: Value(now)),
        );
      }
    });
    for (var i = 0; i < orderedIds.length; i++) {
      await _enqueue('update', {
        'id': orderedIds[i],
        'sort_order': i,
        'updated_at': now.toUtc().toIso8601String(),
      });
    }
  }

  /// Borra una cuenta vacía. Si tiene movimientos se rechaza para no
  /// dejar transacciones huérfanas (la UI debe ofrecer moverlos primero).
  Future<void> deleteAccount(String id) async {
    final uid = await _uid();

    final transactionCount = _db.financeTransactions.id.count();
    final query = _db.selectOnly(_db.financeTransactions)
      ..addColumns([transactionCount])
      ..where(
        _db.financeTransactions.accountId.equals(id) |
            _db.financeTransactions.toAccountId.equals(id),
      );
    if (uid != null) {
      query.where(_db.financeTransactions.userId.equals(uid));
    }
    final row = await query.getSingle();
    if ((row.read(transactionCount) ?? 0) > 0) {
      throw const FinanceEntityInUseException(
        'La cuenta tiene movimientos asociados. Elimínalos o muévelos '
        'antes de borrarla.',
      );
    }

    final deleteQuery = _db.delete(_db.financeAccounts)
      ..where((t) => t.id.equals(id));
    if (uid != null) deleteQuery.where((t) => t.userId.equals(uid));
    await deleteQuery.go();
    await _enqueue('delete', {'id': id});
  }

  Selectable<FinanceAccountRow> _query(
    String? uid, {
    required bool includeHidden,
  }) {
    final query = _db.select(_db.financeAccounts)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (uid != null) {
      query.where((t) => t.userId.equals(uid));
    }
    if (!includeHidden) {
      query.where((t) => t.isHidden.equals(false));
    }
    return query;
  }

  Future<int> _nextSortOrder(String? uid) async {
    final maxOrder = _db.financeAccounts.sortOrder.max();
    final query = _db.selectOnly(_db.financeAccounts)
      ..addColumns([maxOrder]);
    if (uid != null) query.where(_db.financeAccounts.userId.equals(uid));
    final row = await query.getSingle();
    return (row.read(maxOrder) ?? -1) + 1;
  }

  FinanceAccount _toDomain(FinanceAccountRow row) => FinanceAccount(
    id: row.id,
    name: row.name,
    type: FinanceAccountType.fromWire(row.type),
    initialBalance: row.initialBalance,
    currentBalance: row.currentBalance,
    isHidden: row.isHidden,
    sortOrder: row.sortOrder,
    updatedAt: row.updatedAt,
  );

  Map<String, dynamic> _payload(FinanceAccount account) => {
    'id': account.id,
    'name': account.name,
    'type': account.type.name,
    'initial_balance': account.initialBalance,
    'current_balance': account.currentBalance,
    'is_hidden': account.isHidden,
    'sort_order': account.sortOrder,
    'updated_at': account.updatedAt.toUtc().toIso8601String(),
  };

  Future<void> _enqueue(String op, Map<String, dynamic> payload) async {
    final queue = _sync;
    if (queue == null) return;
    try {
      await queue.enqueue(
        op: op,
        tableName: 'finance_accounts',
        payload: payload,
      );
    } catch (error) {
      debugPrint('FinanceAccountRepository sync: $error');
    }
  }
}

final financeAccountRepositoryProvider = Provider<FinanceAccountRepository>((
  ref,
) {
  return FinanceAccountRepository(
    ref.watch(appDatabaseProvider),
    sync: ref.watch(financeSyncServiceProvider),
    userId: financeCurrentUserId,
  );
});
