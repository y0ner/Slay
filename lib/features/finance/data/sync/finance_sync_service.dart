import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_config.dart';
import '../../../../data/local/app_database.dart';
import '../../../../data/sync/connectivity_provider.dart';
import '../../../../data/sync/sync_service.dart';
import '../../../../data/sync/sync_state.dart';
import '../../domain/finance_balance.dart';
import '../../domain/finance_transaction.dart';
import 'finance_sync_queue.dart';

enum FinanceSyncPhase { disabled, idle, syncing, synced, error }

/// Estado de sincronización exclusivo del módulo de Finanzas.
class FinanceSyncStatus {
  const FinanceSyncStatus({
    required this.phase,
    required this.pendingCount,
    required this.isOnline,
    this.lastError,
    this.lastSyncedAt,
  });

  const FinanceSyncStatus.disabled()
    : phase = FinanceSyncPhase.disabled,
      pendingCount = 0,
      isOnline = false,
      lastError = null,
      lastSyncedAt = null;

  final FinanceSyncPhase phase;
  final int pendingCount;
  final bool isOnline;
  final String? lastError;
  final DateTime? lastSyncedAt;

  FinanceSyncStatus copyWith({
    FinanceSyncPhase? phase,
    int? pendingCount,
    bool? isOnline,
    String? lastError,
    DateTime? lastSyncedAt,
  }) {
    return FinanceSyncStatus(
      phase: phase ?? this.phase,
      pendingCount: pendingCount ?? this.pendingCount,
      isOnline: isOnline ?? this.isOnline,
      lastError: lastError,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

/// Sincronización bidireccional de Finanzas.
///
/// Los cambios locales se guardan primero en Drift y se encolan en la
/// misma `pending_ops` que usa Slay. [SyncService] los empuja a Supabase;
/// este servicio, cuando no quedan operaciones financieras pendientes,
/// hace el pull remoto y reconcilia por `updated_at`.
///
/// Los snapshots locales permiten distinguir una fila remota borrada de
/// una fila local que todavía no se subió. Sin ellos, un pull ingenuo
/// resucitaría datos borrados o perdería datos creados offline.
class FinanceSyncService implements FinanceSyncQueue {
  FinanceSyncService({
    required this.db,
    required this.syncService,
    required this.client,
  });

  final AppDatabase db;
  final SyncService syncService;
  final SupabaseClient client;

  static const _financeTables = {
    'finance_accounts',
    'finance_categories',
    'finance_transactions',
  };

  final StreamController<FinanceSyncStatus> _controller =
      StreamController<FinanceSyncStatus>.broadcast();
  FinanceSyncStatus _status = const FinanceSyncStatus(
    phase: FinanceSyncPhase.idle,
    pendingCount: 0,
    isOnline: true,
  );

  Timer? _debounce;
  bool _syncing = false;
  bool _isOnline = true;
  bool _disposed = false;

  Stream<FinanceSyncStatus> watch() async* {
    yield _status;
    yield* _controller.stream;
  }

  String? get _userId => client.auth.currentUser?.id;

  void attach(Ref ref) {
    ref.listen<AsyncValue<bool>>(connectivityProvider, (_, next) {
      final online = next.maybeWhen(data: (value) => value, orElse: () => true);
      _isOnline = online;
      _emit(_status.copyWith(isOnline: online));
      if (online) _scheduleSync();
    });

    // Cuando la cola global termina de empujar (incluidas las ops de
    // Finanzas), refrescamos el estado y hacemos pull si quedó vacía.
    ref.listen<AsyncValue<SyncStatus>>(syncStatusProvider, (_, next) {
      final global = next.valueOrNull;
      if (global == null) return;
      if (global.state == SyncState.synced && global.pendingCount == 0) {
        _scheduleSync();
      }
    });

    unawaited(_refreshPending());
  }

  @override
  Future<void> enqueue({
    required String op,
    required String tableName,
    required Map<String, dynamic> payload,
  }) async {
    final userId = _userId;
    if (userId == null) return;

    await syncService.enqueue(
      op: op,
      tableName: tableName,
      payload: {...payload, 'user_id': userId},
    );
    await _refreshPending();
  }

  /// Empuja la cola y, si no quedan operaciones financieras pendientes,
  /// trae los cambios remotos.
  Future<void> syncNow() async {
    if (_disposed || _syncing) return;

    final userId = _userId;
    if (userId == null) {
      await _refreshPending();
      return;
    }
    if (!_isOnline) {
      _emit(_status.copyWith(isOnline: false));
      return;
    }

    _syncing = true;
    _emit(
      _status.copyWith(
        phase: FinanceSyncPhase.syncing,
        isOnline: true,
        lastError: null,
      ),
    );

    try {
      await syncService.processQueue();
      final pending = await _pendingFinanceCount();
      if (pending > 0) {
        _emit(
          _status.copyWith(
            phase: FinanceSyncPhase.error,
            pendingCount: pending,
            lastError:
                'Hay operaciones pendientes. Se reintentarán al reconectar.',
          ),
        );
        return;
      }

      await _pullRemote(userId);
      _emit(
        _status.copyWith(
          phase: FinanceSyncPhase.synced,
          pendingCount: 0,
          isOnline: true,
          lastError: null,
          lastSyncedAt: DateTime.now(),
        ),
      );
    } catch (error) {
      final pending = await _safePendingCount();
      _emit(
        _status.copyWith(
          phase: FinanceSyncPhase.error,
          pendingCount: pending,
          lastError: _cleanError(error),
        ),
      );
    } finally {
      _syncing = false;
    }
  }

  Future<void> refreshPending() => _refreshPending();

  /// Cambios de Finanzas que todavía no se subieron a Supabase.
  Future<int> pendingCount() => _pendingFinanceCount();

  void _scheduleSync() {
    if (_disposed) return;
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 900),
      () => unawaited(syncNow()),
    );
  }

  Future<void> _refreshPending() async {
    final pending = await _safePendingCount();
    _emit(_status.copyWith(pendingCount: pending));
  }

  Future<int> _safePendingCount() async {
    try {
      return await _pendingFinanceCount();
    } catch (_) {
      return _status.pendingCount;
    }
  }

  Future<int> _pendingFinanceCount() async {
    final ops = await db.allPendingOps();
    return ops.where((op) => _financeTables.contains(op.targetTable)).length;
  }

  Future<void> _pullRemote(String userId) async {
    await _syncAccounts(userId);
    await _syncCategories(userId);
    await _syncTransactions(userId);
    await _recalculateBalances(userId);
  }

  // ── Cuentas ─────────────────────────────────────────────────

  Future<void> _syncAccounts(String userId) async {
    const table = 'finance_accounts';
    final remoteRows = await _remoteRows(table, userId);
    final remoteById = {
      for (final row in remoteRows)
        if (_string(row['id']).isNotEmpty) _string(row['id']): row,
    };
    final localRows = await (db.select(
      db.financeAccounts,
    )..where((t) => t.userId.equals(userId))).get();
    final localById = {for (final row in localRows) row.id: row};
    final snapshots = await _snapshotIds(table, userId);
    final knownIds = <String>{};
    final toPush = <Map<String, dynamic>>[];
    final toDelete = <String>[];

    for (final entry in remoteById.entries) {
      final remote = entry.value;
      final local = localById[entry.key];
      knownIds.add(entry.key);

      if (local == null) {
        await _insertRemoteAccount(remote, userId);
        continue;
      }

      final remoteUpdated = _date(remote['updated_at']);
      if (remoteUpdated.isAfter(local.updatedAt)) {
        await _updateLocalAccount(remote, userId);
      } else if (local.updatedAt.isAfter(remoteUpdated)) {
        toPush.add(_accountPayload(local));
      }
    }

    for (final local in localRows) {
      if (remoteById.containsKey(local.id)) continue;
      if (snapshots.contains(local.id)) {
        toDelete.add(local.id);
      } else {
        toPush.add(_accountPayload(local));
        knownIds.add(local.id);
      }
    }

    if (toPush.isNotEmpty) {
      await _upsertRemote(table, userId, toPush);
    }
    for (final id in toDelete) {
      await (db.delete(db.financeAccounts)..where(
            (t) => t.id.equals(id) & t.userId.equals(userId),
          ))
          .go();
    }
    await _replaceSnapshots(table, userId, knownIds);
  }

  Future<void> _insertRemoteAccount(
    Map<String, dynamic> row,
    String userId,
  ) async {
    await db
        .into(db.financeAccounts)
        .insert(
          FinanceAccountsCompanion.insert(
            id: _string(row['id']),
            userId: Value(userId),
            name: _string(row['name']),
            type: _string(row['type']),
            initialBalance: Value(_double(row['initial_balance'])),
            currentBalance: Value(_double(row['current_balance'])),
            isHidden: Value(_bool(row['is_hidden'])),
            sortOrder: Value(_int(row['sort_order'])),
            updatedAt: _date(row['updated_at']),
          ),
        );
  }

  Future<void> _updateLocalAccount(
    Map<String, dynamic> row,
    String userId,
  ) async {
    await (db.update(db.financeAccounts)..where(
          (t) => t.id.equals(_string(row['id'])) & t.userId.equals(userId),
        ))
        .write(
      FinanceAccountsCompanion(
        name: Value(_string(row['name'])),
        type: Value(_string(row['type'])),
        initialBalance: Value(_double(row['initial_balance'])),
        currentBalance: Value(_double(row['current_balance'])),
        isHidden: Value(_bool(row['is_hidden'])),
        sortOrder: Value(_int(row['sort_order'])),
        updatedAt: Value(_date(row['updated_at'])),
      ),
    );
  }

  Map<String, dynamic> _accountPayload(FinanceAccountRow row) => {
    'id': row.id,
    'name': row.name,
    'type': row.type,
    'initial_balance': row.initialBalance,
    'current_balance': row.currentBalance,
    'is_hidden': row.isHidden,
    'sort_order': row.sortOrder,
    'updated_at': _iso(row.updatedAt),
  };

  // ── Categorías ──────────────────────────────────────────────

  Future<void> _syncCategories(String userId) async {
    const table = 'finance_categories';
    final remoteRows = await _remoteRows(table, userId);
    final remoteById = {
      for (final row in remoteRows)
        if (_string(row['id']).isNotEmpty) _string(row['id']): row,
    };
    final localRows = await (db.select(
      db.financeCategories,
    )..where((t) => t.userId.equals(userId))).get();
    final localById = {for (final row in localRows) row.id: row};
    final snapshots = await _snapshotIds(table, userId);
    final knownIds = <String>{};
    final toPush = <Map<String, dynamic>>[];
    final toDelete = <String>[];

    for (final entry in remoteById.entries) {
      final remote = entry.value;
      final local = localById[entry.key];
      knownIds.add(entry.key);

      if (local == null) {
        await _insertRemoteCategory(remote, userId);
        continue;
      }

      final remoteUpdated = _date(remote['updated_at']);
      if (remoteUpdated.isAfter(local.updatedAt)) {
        await _updateLocalCategory(remote, userId);
      } else if (local.updatedAt.isAfter(remoteUpdated)) {
        toPush.add(_categoryPayload(local));
      }
    }

    for (final local in localRows) {
      if (remoteById.containsKey(local.id)) continue;
      if (snapshots.contains(local.id)) {
        toDelete.add(local.id);
      } else {
        toPush.add(_categoryPayload(local));
        knownIds.add(local.id);
      }
    }

    if (toPush.isNotEmpty) {
      await _upsertRemote(table, userId, toPush);
    }
    for (final id in toDelete) {
      await (db.update(db.financeTransactions)..where(
            (t) => t.categoryId.equals(id) & t.userId.equals(userId),
          ))
          .write(const FinanceTransactionsCompanion(categoryId: Value(null)));
      await (db.delete(db.financeCategories)..where(
            (t) => t.id.equals(id) & t.userId.equals(userId),
          ))
          .go();
    }
    await _replaceSnapshots(table, userId, knownIds);
  }

  Future<void> _insertRemoteCategory(
    Map<String, dynamic> row,
    String userId,
  ) async {
    await db
        .into(db.financeCategories)
        .insert(
          FinanceCategoriesCompanion.insert(
            id: _string(row['id']),
            userId: Value(userId),
            name: _string(row['name']),
            type: _string(row['type']),
            icon: Value(_nullableString(row['icon'])),
            color: Value(_nullableString(row['color'])),
            sortOrder: Value(_int(row['sort_order'])),
            updatedAt: _date(row['updated_at']),
          ),
        );
  }

  Future<void> _updateLocalCategory(
    Map<String, dynamic> row,
    String userId,
  ) async {
    await (db.update(db.financeCategories)..where(
          (t) => t.id.equals(_string(row['id'])) & t.userId.equals(userId),
        ))
        .write(
      FinanceCategoriesCompanion(
        name: Value(_string(row['name'])),
        type: Value(_string(row['type'])),
        icon: Value(_nullableString(row['icon'])),
        color: Value(_nullableString(row['color'])),
        sortOrder: Value(_int(row['sort_order'])),
        updatedAt: Value(_date(row['updated_at'])),
      ),
    );
  }

  Map<String, dynamic> _categoryPayload(FinanceCategoryRow row) => {
    'id': row.id,
    'name': row.name,
    'type': row.type,
    'icon': row.icon,
    'color': row.color,
    'sort_order': row.sortOrder,
    'updated_at': _iso(row.updatedAt),
  };

  // ── Transacciones ───────────────────────────────────────────

  Future<void> _syncTransactions(String userId) async {
    const table = 'finance_transactions';
    final remoteRows = await _remoteRows(table, userId);
    final remoteById = {
      for (final row in remoteRows)
        if (_string(row['id']).isNotEmpty) _string(row['id']): row,
    };
    final localRows = await (db.select(
      db.financeTransactions,
    )..where((t) => t.userId.equals(userId))).get();
    final localById = {for (final row in localRows) row.id: row};
    final snapshots = await _snapshotIds(table, userId);
    final knownIds = <String>{};
    final toPush = <Map<String, dynamic>>[];
    final toDelete = <String>[];

    for (final entry in remoteById.entries) {
      final remote = entry.value;
      final local = localById[entry.key];
      knownIds.add(entry.key);

      if (local == null) {
        await _insertRemoteTransaction(remote, userId);
        continue;
      }

      final remoteUpdated = _date(remote['updated_at']);
      if (remoteUpdated.isAfter(local.updatedAt)) {
        await _updateLocalTransaction(remote, userId);
      } else if (local.updatedAt.isAfter(remoteUpdated)) {
        toPush.add(_transactionPayload(local));
      }
    }

    for (final local in localRows) {
      if (remoteById.containsKey(local.id)) continue;
      if (snapshots.contains(local.id)) {
        toDelete.add(local.id);
      } else {
        toPush.add(_transactionPayload(local));
        knownIds.add(local.id);
      }
    }

    if (toPush.isNotEmpty) {
      await _upsertRemote(table, userId, toPush);
    }
    for (final id in toDelete) {
      await (db.delete(db.financeTransactions)..where(
            (t) => t.id.equals(id) & t.userId.equals(userId),
          ))
          .go();
    }
    await _replaceSnapshots(table, userId, knownIds);
  }

  Future<void> _insertRemoteTransaction(
    Map<String, dynamic> row,
    String userId,
  ) async {
    await db
        .into(db.financeTransactions)
        .insert(
          FinanceTransactionsCompanion.insert(
            id: _string(row['id']),
            userId: Value(userId),
            type: _string(row['type']),
            amount: _double(row['amount']),
            accountId: _string(row['account_id']),
            date: _date(row['date']),
            updatedAt: _date(row['updated_at']),
            fee: Value(_double(row['fee'])),
            categoryId: Value(_nullableString(row['category_id'])),
            toAccountId: Value(_nullableString(row['to_account_id'])),
            note: Value(_nullableString(row['note'])),
            description: Value(_nullableString(row['description'])),
            tag: Value(_nullableString(row['tag'])),
            imagePath: Value(_nullableString(row['image_path'])),
            isFavorite: Value(_bool(row['is_favorite'])),
          ),
        );
  }

  Future<void> _updateLocalTransaction(
    Map<String, dynamic> row,
    String userId,
  ) async {
    await (db.update(db.financeTransactions)..where(
          (t) => t.id.equals(_string(row['id'])) & t.userId.equals(userId),
        ))
        .write(
      FinanceTransactionsCompanion(
        type: Value(_string(row['type'])),
        amount: Value(_double(row['amount'])),
        fee: Value(_double(row['fee'])),
        categoryId: Value(_nullableString(row['category_id'])),
        accountId: Value(_string(row['account_id'])),
        toAccountId: Value(_nullableString(row['to_account_id'])),
        date: Value(_date(row['date'])),
        note: Value(_nullableString(row['note'])),
        description: Value(_nullableString(row['description'])),
        tag: Value(_nullableString(row['tag'])),
        imagePath: Value(_nullableString(row['image_path'])),
        isFavorite: Value(_bool(row['is_favorite'])),
        updatedAt: Value(_date(row['updated_at'])),
      ),
    );
  }

  Map<String, dynamic> _transactionPayload(FinanceTransactionRow row) => {
    'id': row.id,
    'type': row.type,
    'amount': row.amount,
    'fee': row.fee,
    'category_id': row.categoryId,
    'account_id': row.accountId,
    'to_account_id': row.toAccountId,
    'date': _iso(row.date),
    'note': row.note,
    'description': row.description,
    'tag': row.tag,
    'image_path': row.imagePath,
    'is_favorite': row.isFavorite,
    'updated_at': _iso(row.updatedAt),
  };

  // ── Saldos y helpers ────────────────────────────────────────

  Future<void> _recalculateBalances(String userId) async {
    final accounts = await (db.select(
      db.financeAccounts,
    )..where((t) => t.userId.equals(userId))).get();
    final transactions = (await (db.select(
      db.financeTransactions,
    )..where((t) => t.userId.equals(userId))).get())
        .map(
          (row) => FinanceTransaction(
            id: row.id,
            type: FinanceTransactionType.fromWire(row.type),
            amount: row.amount,
            fee: row.fee,
            categoryId: row.categoryId,
            accountId: row.accountId,
            toAccountId: row.toAccountId,
            date: row.date,
            updatedAt: row.updatedAt,
          ),
        )
        .toList(growable: false);

    for (final account in accounts) {
      final balance = computeAccountBalance(
        accountId: account.id,
        initialBalance: account.initialBalance,
        transactions: transactions,
      );
      if ((balance - account.currentBalance).abs() < 0.005) continue;
      await (db.update(db.financeAccounts)..where(
            (t) => t.id.equals(account.id) & t.userId.equals(userId),
          ))
          .write(FinanceAccountsCompanion(currentBalance: Value(balance)));
    }
  }

  /// PostgREST devuelve como máximo 1.000 filas por request. Sin paginar,
  /// un usuario con más movimientos vería desaparecer del local los que
  /// no entraron en la primera página, porque el reconciliador los
  /// interpretaría como borrados remotos.
  static const int _remotePageSize = 1000;

  Future<List<Map<String, dynamic>>> _remoteRows(
    String table,
    String userId,
  ) async {
    final result = <Map<String, dynamic>>[];
    var offset = 0;

    while (true) {
      final rows = await client
          .from(table)
          .select()
          .eq('user_id', userId)
          .order('id', ascending: true)
          .range(offset, offset + _remotePageSize - 1);
      final page = rows.whereType<Map<String, dynamic>>().toList(
        growable: false,
      );
      result.addAll(page);
      if (page.length < _remotePageSize) break;
      offset += _remotePageSize;
    }

    return result;
  }

  Future<void> _upsertRemote(
    String table,
    String userId,
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return;
    await client.from(table).upsert([
      for (final row in rows) {...row, 'user_id': userId},
    ], onConflict: 'id,user_id');
  }

  Future<Set<String>> _snapshotIds(String table, String userId) async {
    final rows = await (db.select(db.financeSyncSnapshots)..where(
          (t) => t.targetTable.equals(table) & t.userId.equals(userId),
        ))
        .get();
    return {for (final row in rows) row.entityId};
  }

  Future<void> _replaceSnapshots(
    String table,
    String userId,
    Set<String> ids,
  ) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await (db.delete(db.financeSyncSnapshots)..where(
            (t) => t.targetTable.equals(table) & t.userId.equals(userId),
          ))
          .go();
      if (ids.isEmpty) return;
      await db.batch(
        (batch) => batch.insertAll(db.financeSyncSnapshots, [
          for (final id in ids)
            FinanceSyncSnapshotsCompanion.insert(
              targetTable: table,
              entityId: id,
              syncedAt: now,
              userId: Value(userId),
            ),
        ]),
      );
    });
  }

  void _emit(FinanceSyncStatus status) {
    _status = status;
    if (_disposed || _controller.isClosed) return;
    _controller.add(status);
  }

  Future<void> dispose() async {
    _disposed = true;
    _debounce?.cancel();
    await _controller.close();
  }

  static String _cleanError(Object error) {
    final text = error.toString();
    return text.length <= 300 ? text : text.substring(0, 300);
  }

  static String _iso(DateTime date) => date.toUtc().toIso8601String();

  static String _string(Object? value) => value?.toString() ?? '';

  static String? _nullableString(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static double _double(Object? value) => value is num ? value.toDouble() : 0;

  static int _int(Object? value) => value is num ? value.toInt() : 0;

  static bool _bool(Object? value) => value == true;

  static DateTime _date(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    return parsed?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
}

final financeSyncServiceProvider = Provider<FinanceSyncService?>((ref) {
  if (!SupabaseConfig.isConfigured) return null;

  final service = FinanceSyncService(
    db: ref.watch(appDatabaseProvider),
    syncService: ref.watch(syncServiceProvider),
    client: Supabase.instance.client,
  );
  service.attach(ref);
  ref.onDispose(service.dispose);
  return service;
});

final financeSyncStatusProvider = StreamProvider<FinanceSyncStatus>((ref) {
  final service = ref.watch(financeSyncServiceProvider);
  return service?.watch() ?? Stream.value(const FinanceSyncStatus.disabled());
});
