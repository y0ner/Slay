import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/local/app_database.dart';
import '../../domain/finance_category.dart';
import '../finance_scope.dart';
import '../finance_seed_categories.dart';
import '../sync/finance_sync_queue.dart';
import '../sync/finance_sync_service.dart';
import 'finance_exceptions.dart';

/// Acceso local (Drift) a las categorías de ingreso/gasto.
///
/// La siembra inicial se ejecuta de forma perezosa y idempotente desde
/// [ensureSeeded] (también la dispara [watchCategories] antes de emitir),
/// así el módulo nunca arranca con la lista vacía.
class FinanceCategoryRepository {
  FinanceCategoryRepository(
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
  static final RegExp _hexColor = RegExp(r'^#[0-9A-Fa-f]{6}$');

  Stream<List<FinanceCategory>> watchCategories({
    FinanceCategoryType? type,
  }) async* {
    final uid = await _uid();
    await ensureSeeded();
    yield* _query(
      uid,
      type: type,
    ).watch().map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  Future<List<FinanceCategory>> getCategories({
    FinanceCategoryType? type,
  }) async {
    final uid = await _uid();
    await ensureSeeded();
    final rows = await _query(uid, type: type).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  Future<FinanceCategory?> getById(String id) async {
    final uid = await _uid();
    final query = _db.select(_db.financeCategories)
      ..where((t) => t.id.equals(id));
    if (uid != null) query.where((t) => t.userId.equals(uid));
    final row = await query.getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  /// Inserta las categorías por defecto de los screenshots si el tipo
  /// correspondiente todavía no tiene ninguna fila.
  Future<void> ensureSeeded() async {
    final uid = await _uid();

    await _db.transaction(() async {
      for (final type in FinanceCategoryType.values) {
        final count = _db.financeCategories.id.count();
        final countQuery = _db.selectOnly(_db.financeCategories)
          ..addColumns([count])
          ..where(_db.financeCategories.type.equals(type.name));
        if (uid != null) {
          countQuery.where(_db.financeCategories.userId.equals(uid));
        }
        final row = await countQuery.getSingle();
        if ((row.read(count) ?? 0) > 0) continue;

        // Fecha vieja a propósito: si la categoría ya existe en Supabase,
        // debe ganar la versión remota y no el seed por defecto.
        final seedTimestamp = DateTime.utc(2000);
        final companions = [
          for (final seed in financeSeedCategories.where((s) => s.type == type))
            FinanceCategoriesCompanion.insert(
              id: seed.id,
              userId: Value(uid ?? ''),
              name: seed.name,
              type: seed.type.name,
              icon: Value(seed.icon),
              color: Value(seed.color),
              sortOrder: Value(seed.sortOrder),
              updatedAt: seedTimestamp,
            ),
        ];
        if (companions.isEmpty) continue;
        await _db.batch(
          (batch) => batch.insertAllOnConflictUpdate(
            _db.financeCategories,
            companions,
          ),
        );
      }
    });
  }

  Future<FinanceCategory> createCategory({
    required String name,
    required FinanceCategoryType type,
    String? icon,
    String? color,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const FinanceValidationException(
        'El nombre de la categoría es obligatorio.',
      );
    }

    final uid = await _writableUid();
    final sortOrder = await _nextSortOrder(type, uid.isEmpty ? null : uid);
    final cleanColor =
        _cleanOptional(color) ??
        financeCategoryPalette[sortOrder % financeCategoryPalette.length];
    if (!_hexColor.hasMatch(cleanColor)) {
      throw const FinanceValidationException(
        'El color de la categoría debe tener formato #RRGGBB.',
      );
    }

    final now = DateTime.now();
    final id = _uuid.v4();
    final cleanIcon = _cleanOptional(icon);

    await _db
        .into(_db.financeCategories)
        .insert(
          FinanceCategoriesCompanion.insert(
            id: id,
            userId: Value(uid),
            name: cleanName,
            type: type.name,
            icon: Value(cleanIcon),
            color: Value(cleanColor),
            sortOrder: Value(sortOrder),
            updatedAt: now,
          ),
        );

    final category = FinanceCategory(
      id: id,
      name: cleanName,
      type: type,
      icon: cleanIcon,
      color: cleanColor,
      sortOrder: sortOrder,
      updatedAt: now,
    );
    await _enqueue('create', _payload(category));
    return category;
  }

  /// Reemplaza los campos editables de la categoría. El [type] no se
  /// cambia: una categoría con movimientos no puede mutar de ingreso a
  /// gasto sin corromper los reportes históricos.
  Future<FinanceCategory> updateCategory({
    required String id,
    required String name,
    required String? icon,
    required String? color,
  }) async {
    final existing = await getById(id);
    if (existing == null) {
      throw FinanceValidationException('No existe la categoría $id.');
    }
    final uid = await _uid();

    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const FinanceValidationException(
        'El nombre de la categoría es obligatorio.',
      );
    }

    final cleanColor = _cleanOptional(color);
    if (cleanColor != null && !_hexColor.hasMatch(cleanColor)) {
      throw const FinanceValidationException(
        'El color de la categoría debe tener formato #RRGGBB.',
      );
    }

    final updateQuery = _db.update(_db.financeCategories)
      ..where((t) => t.id.equals(id));
    if (uid != null) updateQuery.where((t) => t.userId.equals(uid));
    await updateQuery.write(
      FinanceCategoriesCompanion(
        name: Value(cleanName),
        icon: Value(_cleanOptional(icon)),
        color: Value(cleanColor),
        updatedAt: Value(DateTime.now()),
      ),
    );

    final updated = await getById(id);
    if (updated == null) {
      throw FinanceValidationException('No existe la categoría $id.');
    }
    await _enqueue('update', _payload(updated));
    return updated;
  }

  Future<void> deleteCategory(String id) async {
    final uid = await _uid();

    final transactionCount = _db.financeTransactions.id.count();
    final query = _db.selectOnly(_db.financeTransactions)
      ..addColumns([transactionCount])
      ..where(_db.financeTransactions.categoryId.equals(id));
    if (uid != null) query.where(_db.financeTransactions.userId.equals(uid));
    final row = await query.getSingle();
    if ((row.read(transactionCount) ?? 0) > 0) {
      throw const FinanceEntityInUseException(
        'La categoría tiene movimientos asociados. Cámbialos de categoría '
        'antes de borrarla.',
      );
    }

    final deleteQuery = _db.delete(_db.financeCategories)
      ..where((t) => t.id.equals(id));
    if (uid != null) deleteQuery.where((t) => t.userId.equals(uid));
    await deleteQuery.go();
    await _enqueue('delete', {'id': id});
  }

  Future<void> reorderCategories(List<String> orderedIds) async {
    final uid = await _uid();
    final now = DateTime.now();
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        final query = _db.update(_db.financeCategories)
          ..where((t) => t.id.equals(orderedIds[i]));
        if (uid != null) query.where((t) => t.userId.equals(uid));
        await query.write(
          FinanceCategoriesCompanion(
            sortOrder: Value(i),
            updatedAt: Value(now),
          ),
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

  Selectable<FinanceCategoryRow> _query(
    String? uid, {
    FinanceCategoryType? type,
  }) {
    final query = _db.select(_db.financeCategories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (uid != null) {
      query.where((t) => t.userId.equals(uid));
    }
    if (type != null) {
      query.where((t) => t.type.equals(type.name));
    }
    return query;
  }

  Future<int> _nextSortOrder(FinanceCategoryType type, String? uid) async {
    final maxOrder = _db.financeCategories.sortOrder.max();
    final query = _db.selectOnly(_db.financeCategories)
      ..addColumns([maxOrder])
      ..where(_db.financeCategories.type.equals(type.name));
    if (uid != null) query.where(_db.financeCategories.userId.equals(uid));
    final row = await query.getSingle();
    return (row.read(maxOrder) ?? -1) + 1;
  }

  FinanceCategory _toDomain(FinanceCategoryRow row) => FinanceCategory(
    id: row.id,
    name: row.name,
    type: FinanceCategoryType.fromWire(row.type),
    icon: row.icon,
    color: row.color,
    sortOrder: row.sortOrder,
    updatedAt: row.updatedAt,
  );

  Map<String, dynamic> _payload(FinanceCategory category) => {
    'id': category.id,
    'name': category.name,
    'type': category.type.name,
    'icon': category.icon,
    'color': category.color,
    'sort_order': category.sortOrder,
    'updated_at': category.updatedAt.toUtc().toIso8601String(),
  };

  Future<void> _enqueue(String op, Map<String, dynamic> payload) async {
    final queue = _sync;
    if (queue == null) return;
    try {
      await queue.enqueue(
        op: op,
        tableName: 'finance_categories',
        payload: payload,
      );
    } catch (error) {
      debugPrint('FinanceCategoryRepository sync: $error');
    }
  }

  static String? _cleanOptional(String? value) {
    final clean = value?.trim();
    return (clean == null || clean.isEmpty) ? null : clean;
  }
}

final financeCategoryRepositoryProvider = Provider<FinanceCategoryRepository>((
  ref,
) {
  return FinanceCategoryRepository(
    ref.watch(appDatabaseProvider),
    sync: ref.watch(financeSyncServiceProvider),
    userId: financeCurrentUserId,
  );
});
