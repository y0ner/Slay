import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/finance_account_repository.dart';
import '../data/repositories/finance_category_repository.dart';
import '../data/repositories/finance_transaction_repository.dart';
import '../domain/finance_account.dart';
import '../domain/finance_category.dart';
import '../domain/finance_transaction.dart';

/// Movimientos del mes pedido. El rango es [inicio, inicio del mes
/// siguiente), así no se duplican los bordes de mes.
///
/// Estos providers son la base read-only que consume el shell de la
/// Capa 1; las vistas completas de las capas 3–5 los reutilizan.
final financeMonthlyTransactionsProvider = StreamProvider.autoDispose
    .family<List<FinanceTransaction>, DateTime>((ref, month) {
      final start = DateTime(month.year, month.month);
      final end = DateTime(month.year, month.month + 1);
      return ref
          .watch(financeTransactionRepositoryProvider)
          .watchTransactions(from: start, toExclusive: end);
    });

/// Movimientos de un año completo. La vista Mensual los agrupa por mes y
/// por semana sin volver a consultar la base en cada expansión.
final financeYearTransactionsProvider = StreamProvider.autoDispose
    .family<List<FinanceTransaction>, int>((ref, year) {
      final start = DateTime(year);
      final end = DateTime(year + 1);
      return ref
          .watch(financeTransactionRepositoryProvider)
          .watchTransactions(from: start, toExclusive: end);
    });

/// Rango semiabierto [start, endExclusive) usado por Estadísticas.
///
/// Se define como objeto con igualdad por valor para que el family de
/// Riverpod reutilice el stream cuando el rango no cambió (por ejemplo,
/// al cambiar entre Ingresos y Gastos dentro del mismo período).
class FinanceDateRange {
  const FinanceDateRange({required this.start, required this.endExclusive});

  final DateTime start;
  final DateTime endExclusive;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinanceDateRange &&
          other.start == start &&
          other.endExclusive == endExclusive;

  @override
  int get hashCode => Object.hash(start, endExclusive);
}

/// Movimientos de un rango arbitrario. Lo consumen el selector de período
/// de Estadísticas y el histórico de seis meses de Estadísticas totales.
final financeRangeTransactionsProvider = StreamProvider.autoDispose
    .family<List<FinanceTransaction>, FinanceDateRange>((ref, range) {
      return ref
          .watch(financeTransactionRepositoryProvider)
          .watchTransactions(
            from: range.start,
            toExclusive: range.endExclusive,
          );
    });

/// Todos los movimientos guardados. Lo consume el modo de búsqueda y
/// filtros de Transacciones, que debe poder encontrar movimientos fuera
/// del mes que está visible en la cabecera.
final financeAllTransactionsProvider =
    StreamProvider.autoDispose<List<FinanceTransaction>>((ref) {
      return ref
          .watch(financeTransactionRepositoryProvider)
          .watchTransactions();
    });

/// Cuentas visibles (las ocultas desde el menú de Cuentas no se muestran).
/// Antes de emitir siembra Efectivo/Banco/Tarjeta si la tabla está vacía, para
/// que el formulario de la Capa 2 pueda guardar desde el primer arranque.
final financeVisibleAccountsProvider =
    StreamProvider.autoDispose<List<FinanceAccount>>((ref) async* {
      final repository = ref.watch(financeAccountRepositoryProvider);
      await repository.ensureSeeded();
      yield* repository.watchAccounts();
    });

/// Todas las cuentas, incluidas las ocultas. La pantalla de Cuentas la usa
/// para gestionar visibilidad y orden sin perder de vista las cuentas
/// inactivas; los totales se calculan solo con las visibles.
final financeAllAccountsProvider =
    StreamProvider.autoDispose<List<FinanceAccount>>((ref) async* {
      final repository = ref.watch(financeAccountRepositoryProvider);
      await repository.ensureSeeded();
      yield* repository.watchAccounts(includeHidden: true);
    });

/// Categorías de ingreso y gasto. Escuchar este stream dispara la siembra
/// idempotente de las 25 categorías por defecto.
final financeAllCategoriesProvider =
    StreamProvider.autoDispose<List<FinanceCategory>>((ref) {
      return ref.watch(financeCategoryRepositoryProvider).watchCategories();
    });

/// Categorías filtradas por tipo (ingreso o gasto).
final financeCategoriesByTypeProvider = StreamProvider.autoDispose
    .family<List<FinanceCategory>, FinanceCategoryType>((ref, type) {
      return ref
          .watch(financeCategoryRepositoryProvider)
          .watchCategories(type: type);
    });
