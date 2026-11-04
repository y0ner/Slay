import 'package:drift/drift.dart';

/// Cuentas financieras del módulo de Finanzas (efectivo, banco o tarjeta).
///
/// `currentBalance` se mantiene materializado porque la UI de Cuentas lo
/// consume en cada frame; los repositorios lo recalculan desde
/// `initialBalance` + movimientos después de cada alta/edición/borrado.
@DataClassName('FinanceAccountRow')
class FinanceAccounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'cash' | 'account' | 'card'
  RealColumn get initialBalance => real().withDefault(const Constant(0.0))();
  RealColumn get currentBalance => real().withDefault(const Constant(0.0))();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Categorías de ingreso o gasto (con emoji y color para los badges).
@DataClassName('FinanceCategoryRow')
class FinanceCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'income' | 'expense'
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// IDs de entidades de Finanzas que ya existen en Supabase. Permite
/// distinguir un borrado remoto (hay snapshot, la fila no está arriba)
/// de una fila local que todavía no se subió (no hay snapshot).
@DataClassName('FinanceSyncSnapshotRow')
class FinanceSyncSnapshots extends Table {
  // No se llama `tableName`: Drift reserva ese getter para el nombre
  // físico de la tabla y exige que devuelva un literal.
  TextColumn get targetTable => text()();
  TextColumn get entityId => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {targetTable, entityId};
}

/// Movimientos financieros. `accountId` es la cuenta origen (o la única
/// cuenta en ingresos/gastos) y `toAccountId` solo aplica a transferencias.
@DataClassName('FinanceTransactionRow')
class FinanceTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()(); // 'income' | 'expense' | 'transfer'
  RealColumn get amount => real()();
  RealColumn get fee => real().withDefault(const Constant(0.0))();
  TextColumn get categoryId => text().nullable()();
  TextColumn get accountId => text()();
  TextColumn get toAccountId => text().nullable()();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get tag => text().nullable()();
  TextColumn get imagePath => text().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
