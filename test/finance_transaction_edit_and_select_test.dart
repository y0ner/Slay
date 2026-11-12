import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/core/finance_formatters.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_transaction_repository.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/screens/transaction_form_screen.dart';
import 'package:slay_flutter/features/finance/presentation/screens/transactions_screen.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';

class _MockTransactionRepository extends FinanceTransactionRepository {
  _MockTransactionRepository(super.db);

  final List<String> deletedIds = [];
  FinanceTransaction? lastUpdatedTx;

  @override
  Future<void> deleteTransaction(String id) async {
    deletedIds.add(id);
  }

  @override
  Future<FinanceTransaction> updateTransaction({
    required String id,
    required FinanceTransactionType type,
    required double amount,
    required DateTime date,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    String? note,
    String? tag,
    String? description,
    String? imagePath,
    bool? isFavorite,
    double fee = 0,
  }) async {
    final tx = FinanceTransaction(
      id: id,
      type: type,
      amount: amount,
      date: date,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      note: note,
      tag: tag,
      description: description,
      imagePath: imagePath,
      isFavorite: isFavorite ?? false,
      fee: fee,
      updatedAt: DateTime.now(),
    );
    lastUpdatedTx = tx;
    return tx;
  }
}

void main() {
  late AppDatabase db;
  late _MockTransactionRepository repository;

  final updatedAt = DateTime(2026, 11, 6, 12, 0);
  final cash = FinanceAccount(
    id: 'account-cash',
    name: 'Accounts',
    type: FinanceAccountType.account,
    currentBalance: 500000,
    updatedAt: updatedAt,
  );
  final category = FinanceCategory(
    id: 'category-food',
    name: 'Almuerzo',
    type: FinanceCategoryType.expense,
    icon: '🍛',
    color: '#FA5252',
    updatedAt: updatedAt,
  );

  final tx1 = FinanceTransaction(
    id: 'tx-1',
    type: FinanceTransactionType.expense,
    amount: 60000,
    date: DateTime(2026, 11, 6, 14, 0),
    accountId: cash.id,
    categoryId: category.id,
    note: 'Almuerzo con amigos',
    updatedAt: updatedAt,
  );

  final tx2 = FinanceTransaction(
    id: 'tx-2',
    type: FinanceTransactionType.expense,
    amount: 400000,
    date: DateTime(2026, 11, 6, 15, 0),
    accountId: cash.id,
    categoryId: category.id,
    note: 'Beca',
    updatedAt: updatedAt,
  );

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = _MockTransactionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('TransactionFormScreen Edición', () {
    testWidgets('Precarga datos existentes y actualiza la transacción', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            financeVisibleAccountsProvider.overrideWith((ref) => Stream.value([cash])),
            financeAllCategoriesProvider.overrideWith((ref) => Stream.value([category])),
            financeTransactionRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: FinanceTheme.dark,
            home: TransactionFormScreen(initialTransaction: tx1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Editar gasto'), findsOneWidget);
      expect(find.text('Actualizar'), findsOneWidget);
      expect(find.text('Eliminar'), findsOneWidget);
      expect(find.text('Almuerzo con amigos'), findsOneWidget);

      // Tocar Actualizar
      await tester.tap(find.byKey(const ValueKey('finance_save')));
      await tester.pumpAndSettle();

      expect(repository.lastUpdatedTx, isNotNull);
      expect(repository.lastUpdatedTx!.id, 'tx-1');
      expect(repository.lastUpdatedTx!.amount, 60000);
      expect(repository.lastUpdatedTx!.note, 'Almuerzo con amigos');
    });

    testWidgets('Permite eliminar la transacción desde el formulario', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            financeVisibleAccountsProvider.overrideWith((ref) => Stream.value([cash])),
            financeAllCategoriesProvider.overrideWith((ref) => Stream.value([category])),
            financeTransactionRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: FinanceTheme.dark,
            home: TransactionFormScreen(initialTransaction: tx1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Botón de eliminar en cabecera
      await tester.tap(find.byKey(const ValueKey('finance_form_delete')));
      await tester.pumpAndSettle();

      expect(find.text('Eliminar movimiento'), findsOneWidget);

      // Confirmar eliminación
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(repository.deletedIds, contains('tx-1'));
    });
  });

  group('TransactionsScreen Selección Múltiple', () {
    testWidgets('Long press activa modo selección, suma total y permite eliminar por lote', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            financeVisibleAccountsProvider.overrideWith((ref) => Stream.value([cash])),
            financeAllCategoriesProvider.overrideWith((ref) => Stream.value([category])),
            financeMonthlyTransactionsProvider(DateTime(2026, 11)).overrideWith(
              (ref) => Stream.value([tx1, tx2]),
            ),
            financeTransactionRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: FinanceTheme.dark,
            home: Scaffold(
              body: TransactionsScreen(initialMonth: DateTime(2026, 11)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Long press en la primera transacción
      await tester.longPress(find.byKey(const ValueKey('finance_transaction_tx-1')));
      await tester.pumpAndSettle();

      // Modo selección activado
      expect(find.byKey(const Key('finance_selection_header')), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      expect(find.byKey(const Key('finance_selection_summary_bar')), findsOneWidget);
      expect(find.text('1 Seleccionado.'), findsOneWidget);

      // Tocar la segunda transacción para agregarla
      await tester.tap(find.byKey(const ValueKey('finance_transaction_tx-2')));
      await tester.pumpAndSettle();

      expect(find.text('2 Seleccionado.'), findsOneWidget);
      expect(find.text(FinanceFormatters.formatMoney(460000)), findsWidgets);

      // Tocar botón de eliminar por lote
      await tester.tap(find.byKey(const Key('finance_batch_delete')));
      await tester.pumpAndSettle();

      expect(find.text('Eliminar movimientos'), findsOneWidget);

      // Confirmar eliminación
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(repository.deletedIds, containsAll(['tx-1', 'tx-2']));
    });
  });
}
