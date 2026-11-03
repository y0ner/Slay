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

/// Cuentas visibles (las ocultas desde el menú de Cuentas no se muestran).
final financeVisibleAccountsProvider =
    StreamProvider.autoDispose<List<FinanceAccount>>((ref) {
      return ref.watch(financeAccountRepositoryProvider).watchAccounts();
    });

/// Categorías de ingreso y gasto. Escuchar este stream dispara la siembra
/// idempotente de las 25 categorías por defecto.
final financeAllCategoriesProvider =
    StreamProvider.autoDispose<List<FinanceCategory>>((ref) {
      return ref.watch(financeCategoryRepositoryProvider).watchCategories();
    });
