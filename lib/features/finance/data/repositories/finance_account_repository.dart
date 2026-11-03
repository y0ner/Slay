import 'package:drift/drift.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/local/app_database.dart';
import '../../domain/finance_account.dart';
import '../../domain/money.dart';
import 'finance_exceptions.dart';

/// Acceso local (Drift) a las cuentas del módulo de Finanzas.
///
/// El saldo (`currentBalance`) nunca se edita "a mano" desde la UI: se
/// crea igual al saldo inicial y lo recalculan los repositorios de
/// transacciones cada vez que hay un movimiento.
class FinanceAccountRepository {
  FinanceAccountRepository(this._db);

  final AppDatabase _db;

  static final Uuid _uuid = Uuid();

  /// Crea las tres cuentas base de los screenshots la primera vez que
  /// el módulo abre la pestaña de Cuentas o el formulario. Es idempotente
  /// y solo actúa si la tabla está completamente vacía: si el usuario ya
  /// tiene cuentas (o las creó en la Capa 4), no se toca nada.
  Future<void> ensureSeeded() async {
    final count = _db.financeAccounts.id.count();
    final row = await (_db.selectOnly(
      _db.financeAccounts,
    )..addColumns([count])).getSingle();
    if ((row.read(count) ?? 0) > 0) return;

    final now = DateTime.now();
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.financeAccounts, [
        FinanceAccountsCompanion.insert(
          id: 'c3000000-0000-4000-8000-000000000001',
          name: 'Cash',
          type: FinanceAccountType.cash.name,
          sortOrder: const Value(0),
          updatedAt: now,
        ),
        FinanceAccountsCompanion.insert(
          id: 'c3000000-0000-4000-8000-000000000002',
          name: 'Accounts',
          type: FinanceAccountType.account.name,
          sortOrder: const Value(1),
          updatedAt: now,
        ),
        FinanceAccountsCompanion.insert(
          id: 'c3000000-0000-4000-8000-000000000003',
          name: 'Card',
          type: FinanceAccountType.card.name,
          sortOrder: const Value(2),
          updatedAt: now,
        ),
      ]);
    });
  }

  Stream<List<FinanceAccount>> watchAccounts({bool includeHidden = false}) {
    return _query(
      includeHidden: includeHidden,
    ).watch().map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  Future<List<FinanceAccount>> getAccounts({bool includeHidden = false}) async {
    final rows = await _query(includeHidden: includeHidden).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  Future<FinanceAccount?> getById(String id) async {
    final row = await (_db.select(
      _db.financeAccounts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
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

    final balance = roundMoney(initialBalance);
    final now = DateTime.now();
    final id = _uuid.v4();
    final nextOrder = await _nextSortOrder();

    await _db
        .into(_db.financeAccounts)
        .insert(
          FinanceAccountsCompanion.insert(
            id: id,
            name: cleanName,
            type: type.name,
            initialBalance: Value(balance),
            currentBalance: Value(balance),
            sortOrder: Value(nextOrder),
            updatedAt: now,
          ),
        );

    return FinanceAccount(
      id: id,
      name: cleanName,
      type: type,
      initialBalance: balance,
      currentBalance: balance,
      sortOrder: nextOrder,
      updatedAt: now,
    );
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

    await (_db.update(
      _db.financeAccounts,
    )..where((t) => t.id.equals(id))).write(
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
    return updated;
  }

  Future<void> setHidden(String id, bool hidden) =>
      updateAccount(id, isHidden: hidden);

  /// Renumera `sortOrder` según el orden visual final (drag & drop).
  Future<void> reorder(List<String> orderedIds) async {
    if (orderedIds.isEmpty) return;
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(
          _db.financeAccounts,
        )..where((t) => t.id.equals(orderedIds[i]))).write(
          FinanceAccountsCompanion(
            sortOrder: Value(i),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    });
  }

  /// Borra una cuenta vacía. Si tiene movimientos se rechaza para no
  /// dejar transacciones huérfanas (la UI debe ofrecer moverlos primero).
  Future<void> deleteAccount(String id) async {
    final transactionCount = _db.financeTransactions.id.count();
    final query = _db.selectOnly(_db.financeTransactions)
      ..addColumns([transactionCount])
      ..where(
        _db.financeTransactions.accountId.equals(id) |
            _db.financeTransactions.toAccountId.equals(id),
      );
    final row = await query.getSingle();
    if ((row.read(transactionCount) ?? 0) > 0) {
      throw const FinanceEntityInUseException(
        'La cuenta tiene movimientos asociados. Elimínalos o muévelos '
        'antes de borrarla.',
      );
    }

    await (_db.delete(_db.financeAccounts)..where((t) => t.id.equals(id))).go();
  }

  Selectable<FinanceAccountRow> _query({required bool includeHidden}) {
    final query = _db.select(_db.financeAccounts)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (!includeHidden) {
      query.where((t) => t.isHidden.equals(false));
    }
    return query;
  }

  Future<int> _nextSortOrder() async {
    final maxOrder = _db.financeAccounts.sortOrder.max();
    final row = await (_db.selectOnly(
      _db.financeAccounts,
    )..addColumns([maxOrder])).getSingle();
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
}

final financeAccountRepositoryProvider = Provider<FinanceAccountRepository>((
  ref,
) {
  return FinanceAccountRepository(ref.watch(appDatabaseProvider));
});
