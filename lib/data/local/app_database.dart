import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'finance_tables.dart';

part 'app_database.g.dart';

/// Tabla de operaciones pendientes. Cada vez que una operación contra
/// Supabase falla por red, la encolamos acá para reintentarla al
/// reconectarse.
class PendingOps extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get op => text()();
  TextColumn get targetTable => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
}

/// Mirror local de categorías para que la UI pueda mostrar datos
/// aún sin internet. Se hidrata desde el stream de Supabase.
/// `isLocal = true` indica que la fila todavía no se subió a Supabase
/// (queda en `pending_ops`).
class CachedCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get color => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get taskCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isLocal => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Mirror local de tareas. `isLocal = true` indica que la fila todavía
/// no se subió a Supabase (se subió está en pending_ops).
class CachedTasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get status => text()();
  TextColumn get categoryId => text().nullable()();
  DateTimeColumn get date => dateTime().nullable()();
  DateTimeColumn get reminder => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get subtaskCount => integer().withDefault(const Constant(0))();
  BoolColumn get isLocal => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    PendingOps,
    CachedCategories,
    CachedTasks,
    FinanceAccounts,
    FinanceCategories,
    FinanceTransactions,
    FinanceSyncSnapshots,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Sólo para tests: permite pasar un executor en memoria
  /// (`NativeDatabase.memory()`) sin tocar el archivo real.
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // v1 → v2: agregamos `isLocal` a `CachedCategories`. Como todavía
    // no hidratamos el cache de forma estable, lo más simple es
    // borrar y recrear las tablas de cache con el schema nuevo.
    //
    // v2 → v3: SOLO se crean las tablas de finanzas; el cache de
    // tareas/categorías del usuario se conserva intacto.
    //
    // v3 → v4: se agrega `finance_sync_snapshots`; las tablas de
    // finanzas existentes y sus datos quedan intactos.
    //
    // v4 → v5: aislamiento multi-cuenta. Se agrega `user_id` a las cuatro
    // tablas de Finanzas sin perder ninguna fila: `TableMigration` recrea
    // cada tabla y copia los datos, rellenando la columna nueva con `''`
    // (filas heredadas, sin dueño conocido).
    //
    // `m.createAll()` solo crea las tablas que NO existen; si la
    // tabla ya estaba (de un schema viejo), la deja como está. Por
    // eso el DROP explícito queda limitado a `from < 2`.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        for (final table in [
          'pending_ops',
          'cached_categories',
          'cached_tasks',
        ]) {
          await m.database.customStatement('DROP TABLE IF EXISTS $table');
        }
      }
      await m.createAll();

      // v4 → v5. Después de `createAll()` la tabla nueva ya nace con la
      // columna; solo hay que migrar las que existían con el schema viejo.
      if (from < 5) {
        await _addFinanceUserIdColumns(m);
      }
    },
    // Cold start (instalación nueva) — crear todo desde cero.
    onCreate: (m) async => m.createAll(),
  );

  // ── Pending ops ──────────────────────────────────────────

  Future<int> enqueueOp(PendingOpsCompanion op) =>
      into(pendingOps).insert(op);

  Future<List<PendingOp>> allPendingOps() =>
      (select(pendingOps)..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();

  Future<int> deleteOp(int id) =>
      (delete(pendingOps)..where((t) => t.id.equals(id))).go();

  Future<int> bumpAttempts(int id, String error) =>
      (update(pendingOps)..where((t) => t.id.equals(id))).write(
        PendingOpsCompanion(
          attempts: const Value.absent(),
          lastError: Value(error),
        ),
      )..toString();

  // ── Cached tasks ───────────────────────────────────────

  Future<List<CachedTask>> allCachedTasks() => select(cachedTasks).get();
  Stream<List<CachedTask>> watchCachedTasks() => select(cachedTasks).watch();
  Future<void> upsertTask(CachedTasksCompanion t) =>
      into(cachedTasks).insertOnConflictUpdate(t);
  Future<void> upsertManyTasks(List<CachedTasksCompanion> list) =>
      batch((b) => b.insertAllOnConflictUpdate(cachedTasks, list));
  Future<void> deleteCachedTask(String id) =>
      (delete(cachedTasks)..where((t) => t.id.equals(id))).go();
  Future<void> clearTasks() => delete(cachedTasks).go();

  /// Reemplaza la PK de un task cacheado (id local → id server).
  /// Como `id` es PK, hay que borrar y re-insertar.
  /// Si no existía la fila local, no hace nada.
  Future<void> renameCachedTaskId(String oldId, String newId) async {
    final existing =
        await (select(cachedTasks)..where((t) => t.id.equals(oldId))).getSingleOrNull();
    if (existing == null) return;
    await deleteCachedTask(oldId);
    await upsertTask(CachedTasksCompanion.insert(
      id: newId,
      title: existing.title,
      status: existing.status,
      categoryId: Value(existing.categoryId),
      date: Value(existing.date),
      reminder: Value(existing.reminder),
      sortOrder: Value(existing.sortOrder),
      subtaskCount: Value(existing.subtaskCount),
      isLocal: const Value(false),
      updatedAt: existing.updatedAt,
    ));
  }

  // ── Finanzas ───────────────────────────────────────────
  //
  // Las consultas de finanzas viven en los repositorios de
  // `lib/features/finance/data/repositories/` para mantener el schema
  // local separado de la lógica del módulo.

  /// Usuarios a los que ya se les adoptaron las filas heredadas. Evita
  /// repetir el UPDATE en cada consulta.
  final Set<String> _legacyAdoptedUsers = <String>{};

  /// Borra TODO el estado local de Finanzas: datos, snapshots y las
  /// operaciones pendientes de esas tablas.
  ///
  /// Se ejecuta al cerrar sesión para que en un dispositivo compartido el
  /// siguiente usuario no vea datos del anterior. Las operaciones
  /// pendientes también se descartan: llevan el `user_id` del usuario que
  /// las creó y, al empujarlas con la sesión del siguiente usuario, RLS
  /// las rechazaría para siempre.
  Future<void> clearFinanceData() async {
    await transaction(() async {
      await delete(financeTransactions).go();
      await delete(financeCategories).go();
      await delete(financeAccounts).go();
      await delete(financeSyncSnapshots).go();
      await (delete(pendingOps)..where(
            (t) => t.targetTable.isIn(const [
              'finance_accounts',
              'finance_categories',
              'finance_transactions',
            ]),
          ))
          .go();
    });
    _legacyAdoptedUsers.clear();
  }

  /// Asigna al usuario actual las filas que quedaron sin dueño tras la
  /// migración de esquema v5 (las que tienen `user_id = ''`).
  ///
  /// Los snapshots heredados se **borran** en vez de adoptarse: un snapshot
  /// implica "esta fila ya está en Supabase", y dárselo a filas que nunca se
  /// subieron haría que el primer pull las interpretara como borrados
  /// remotos y las eliminara.
  Future<void> adoptLegacyFinanceRows(String userId) async {
    if (userId.isEmpty || !_legacyAdoptedUsers.add(userId)) return;

    await transaction(() async {
      await (update(
        financeAccounts,
      )..where((t) => t.userId.equals(''))).write(
        FinanceAccountsCompanion(userId: Value(userId)),
      );
      await (update(
        financeCategories,
      )..where((t) => t.userId.equals(''))).write(
        FinanceCategoriesCompanion(userId: Value(userId)),
      );
      await (update(
        financeTransactions,
      )..where((t) => t.userId.equals(''))).write(
        FinanceTransactionsCompanion(userId: Value(userId)),
      );
      await (delete(
        financeSyncSnapshots,
      )..where((t) => t.userId.equals(''))).go();
    });
  }

  /// Agrega `user_id` a las tablas de Finanzas que venían del schema v4.
  Future<void> _addFinanceUserIdColumns(Migrator m) async {
    final migrations = <String, TableMigration>{
      'finance_accounts': TableMigration(
        financeAccounts,
        newColumns: [financeAccounts.userId],
      ),
      'finance_categories': TableMigration(
        financeCategories,
        newColumns: [financeCategories.userId],
      ),
      'finance_transactions': TableMigration(
        financeTransactions,
        newColumns: [financeTransactions.userId],
      ),
      'finance_sync_snapshots': TableMigration(
        financeSyncSnapshots,
        newColumns: [financeSyncSnapshots.userId],
      ),
    };

    for (final entry in migrations.entries) {
      if (!await _tableExists(m, entry.key)) continue;
      if (await _columnExists(m, entry.key, 'user_id')) continue;
      await m.alterTable(entry.value);
    }
  }

  Future<bool> _tableExists(Migrator m, String table) async {
    final rows = await m.database.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable<String>(table)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<bool> _columnExists(Migrator m, String table, String column) async {
    final rows = await m.database.customSelect('PRAGMA table_info($table)').get();
    return rows.any((row) => row.data['name'] == column);
  }

  // ── Cached categories ──────────────────────────────────

  Future<List<CachedCategory>> allCachedCategories() =>
      select(cachedCategories).get();
  Stream<List<CachedCategory>> watchCachedCategories() =>
      (select(cachedCategories)..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();
  Future<void> upsertCategory(CachedCategoriesCompanion c) =>
      into(cachedCategories).insertOnConflictUpdate(c);
  Future<void> upsertManyCategories(List<CachedCategoriesCompanion> list) =>
      batch((b) => b.insertAllOnConflictUpdate(cachedCategories, list));
  Future<void> deleteCachedCategory(String id) =>
      (delete(cachedCategories)..where((t) => t.id.equals(id))).go();
  Future<void> clearCategories() => delete(cachedCategories).go();

  /// Idem `renameCachedTaskId` para categorías.
  Future<void> renameCachedCategoryId(String oldId, String newId) async {
    final existing = await (select(cachedCategories)
          ..where((t) => t.id.equals(oldId)))
        .getSingleOrNull();
    if (existing == null) return;
    await deleteCachedCategory(oldId);
    await upsertCategory(CachedCategoriesCompanion.insert(
      id: newId,
      name: existing.name,
      color: existing.color,
      sortOrder: Value(existing.sortOrder),
      taskCount: Value(existing.taskCount),
      isLocal: const Value(false),
      updatedAt: existing.updatedAt,
    ));
  }
}

/// Carpeta de la DB en desarrollo. `run.sh` la pasa con
/// `--dart-define=SLAY_DB_DIR=<proyecto>/.dev-data` al correr en Linux,
/// para que las pruebas no toquen los datos de la app instalada.
const _devDbDir = String.fromEnvironment('SLAY_DB_DIR');

const _dbFileName = 'slay.db';

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final file = await _resolveDbFile();
    return NativeDatabase.createInBackground(file);
  });
}

/// Resuelve dónde vive `slay.db`:
/// - Desarrollo (`SLAY_DB_DIR` definido): dentro del proyecto.
/// - App instalada: carpeta de datos de la app
///   (Linux: `~/.local/share/com.y0ner.slay_flutter/`; Android: privada).
Future<File> _resolveDbFile() async {
  if (_devDbDir.isNotEmpty) {
    final dir = await Directory(_devDbDir).create(recursive: true);
    return File(p.join(dir.path, _dbFileName));
  }

  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, _dbFileName));
  await _migrateLegacyDb(file);
  return file;
}

/// Versiones anteriores guardaban la DB en la carpeta de documentos
/// (en Linux, `~/Documents/slay.db`). Si existe y la nueva aún no,
/// la movemos para no perder datos ni operaciones pendientes.
Future<void> _migrateLegacyDb(File target) async {
  if (await target.exists()) return;
  try {
    final legacyDir = await getApplicationDocumentsDirectory();
    final legacy = File(p.join(legacyDir.path, _dbFileName));
    if (p.equals(legacy.path, target.path) || !await legacy.exists()) return;

    // Incluye los archivos auxiliares de SQLite si los hubiera.
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final src = File('${legacy.path}$suffix');
      if (!await src.exists()) continue;
      final dst = '${target.path}$suffix';
      try {
        await src.rename(dst);
      } on FileSystemException {
        // `rename` falla entre sistemas de archivos distintos.
        await src.copy(dst);
        await src.delete();
      }
    }
  } catch (_) {
    // Si la migración falla, la app arranca con una DB nueva y se
    // vuelve a hidratar desde Supabase; no bloqueamos el arranque.
  }
}

/// Provider global de la DB local. Se inicializa una sola vez.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
