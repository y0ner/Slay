import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_transaction_repository.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/screens/transaction_form_screen.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';

void main() {
  late AppDatabase db;
  late _RecordingTransactionRepository repository;

  final updatedAt = DateTime(2026, 11, 3, 10, 30);
  final cash = FinanceAccount(
    id: 'account-cash',
    name: 'Cash',
    type: FinanceAccountType.cash,
    currentBalance: 100000,
    updatedAt: updatedAt,
  );
  final bank = FinanceAccount(
    id: 'account-bank',
    name: 'Accounts',
    type: FinanceAccountType.account,
    currentBalance: 500000,
    updatedAt: updatedAt,
  );
  final expenseCategory = FinanceCategory(
    id: 'category-expense',
    name: 'Other',
    type: FinanceCategoryType.expense,
    color: '#FA5252',
    updatedAt: updatedAt,
  );
  final incomeCategory = FinanceCategory(
    id: 'category-income',
    name: 'Beca 🎓',
    type: FinanceCategoryType.income,
    icon: '💵',
    color: '#3B82F6',
    updatedAt: updatedAt,
  );

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = _RecordingTransactionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        financeVisibleAccountsProvider.overrideWith(
          (ref) => Stream.value([cash, bank]),
        ),
        financeAllCategoriesProvider.overrideWith(
          (ref) => Stream.value([expenseCategory, incomeCategory]),
        ),
        financeTransactionRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(theme: FinanceTheme.dark, home: const _FormHost()),
    );
  }

  Future<void> openForm(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.tap(find.byKey(const ValueKey('open_form')));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pump();
  }

  Future<void> enterAmount(WidgetTester tester) async {
    await tester.ensureVisible(
      find.byKey(const ValueKey('finance_amount_field')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('finance_amount_field')));
    await tester.pump();

    await tapKey(tester, 'keypad_2');
    for (var i = 0; i < 4; i++) {
      await tapKey(tester, 'keypad_0');
    }
    await tapKey(tester, 'keypad_done');
  }

  Future<void> selectExpenseCategory(WidgetTester tester) async {
    await tester.ensureVisible(
      find.byKey(const ValueKey('finance_category_field')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('finance_category_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
  }

  testWidgets('valida que el importe sea mayor que cero', (tester) async {
    await openForm(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('finance_save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('finance_save')));
    await tester.pump();

    expect(find.text('Escribe un importe mayor que cero.'), findsOneWidget);
    expect(repository.lastCall, isNull);
  });

  testWidgets('permite cambiar a transferencia con De/A y comisión', (
    tester,
  ) async {
    await openForm(tester);

    await tester.tap(find.byKey(const ValueKey('finance_type_transfer')));
    await tester.pump();

    expect(
      find.byKey(const ValueKey('finance_from_account_field')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('finance_to_account_field')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('finance_fee_field')), findsOneWidget);
    expect(find.byKey(const ValueKey('finance_swap_accounts')), findsOneWidget);
    expect(find.byKey(const ValueKey('finance_category_field')), findsNothing);
  });

  testWidgets('guarda con Guardar y vuelve a la pantalla anterior', (
    tester,
  ) async {
    await openForm(tester);

    await enterAmount(tester);
    await selectExpenseCategory(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('finance_save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('finance_save')));
    await tester.pumpAndSettle();

    expect(repository.lastCall, isNotNull);
    expect(repository.lastCall!.amount, 20000);
    expect(repository.lastCall!.type, FinanceTransactionType.expense);
    expect(find.byKey(const ValueKey('open_form')), findsOneWidget);
    expect(find.text('Abrir formulario'), findsOneWidget);
  });

  testWidgets('guarda con Continuar y limpia importe y nota', (tester) async {
    await openForm(tester);

    await enterAmount(tester);
    expect(find.text('20,000'), findsOneWidget);

    await selectExpenseCategory(tester);
    expect(find.text('Other'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('finance_note_field')),
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('finance_note_field')),
      'Café',
    );
    await tester.pump();

    await tester.ensureVisible(find.byKey(const ValueKey('finance_continue')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('finance_continue')));
    await tester.pumpAndSettle();

    expect(repository.lastCall, isNotNull);
    expect(repository.lastCall!.type, FinanceTransactionType.expense);
    expect(repository.lastCall!.amount, 20000);
    expect(repository.lastCall!.categoryId, expenseCategory.id);
    expect(repository.lastCall!.accountId, cash.id);
    expect(repository.lastCall!.note, 'Café');

    expect(find.text('20,000'), findsNothing);
    expect(find.text('0.00'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('finance_note_field')))
          .controller!
          .text,
      isEmpty,
    );
    expect(
      find.text('Guardado. Importe y nota listos para el siguiente.'),
      findsOneWidget,
    );
  });
}

class _FormHost extends StatelessWidget {
  const _FormHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FinanceColors.background,
      body: Center(
        child: FilledButton(
          key: const ValueKey('open_form'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TransactionFormScreen()),
          ),
          child: const Text('Abrir formulario'),
        ),
      ),
    );
  }
}

class _TransactionCall {
  const _TransactionCall({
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
}

class _RecordingTransactionRepository extends FinanceTransactionRepository {
  _RecordingTransactionRepository(super.db);

  _TransactionCall? lastCall;

  @override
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
    lastCall = _TransactionCall(
      type: type,
      amount: amount,
      fee: fee,
      categoryId: categoryId,
      accountId: accountId,
      toAccountId: toAccountId,
      date: date,
      note: note,
      description: description,
      tag: tag,
    );

    return FinanceTransaction(
      id: 'test-transaction',
      type: type,
      amount: amount,
      fee: fee,
      categoryId: categoryId,
      accountId: accountId,
      toAccountId: toAccountId,
      date: date,
      note: note,
      description: description,
      tag: tag,
      imagePath: imagePath,
      isFavorite: isFavorite,
      updatedAt: DateTime.now(),
    );
  }
}
