import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_account_repository.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/presentation/screens/accounts_screen.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';

void main() {
  late AppDatabase db;
  late FinanceAccountRepository accounts;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    accounts = FinanceAccountRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<_SeededAccounts> seedAccounts() async {
    final cash = await accounts.createAccount(
      name: 'Cash',
      type: FinanceAccountType.cash,
    );
    final bank = await accounts.createAccount(
      name: 'Accounts',
      type: FinanceAccountType.account,
      initialBalance: 217700,
    );
    final card = await accounts.createAccount(
      name: 'Card',
      type: FinanceAccountType.card,
      initialBalance: -50000,
    );
    return _SeededAccounts(cash: cash, bank: bank, card: card);
  }

  Widget buildApp() {
    return ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: FinanceTheme.dark,
        home: const Scaffold(body: AccountsScreen()),
      ),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pump();
    await tester.pumpAndSettle();
  }

  // Desmontar antes de terminar cierra los streams de Drift dentro del
  // cuerpo del test; si se deja al framework, su timer de cancelación de
  // 0 ms queda pendiente y hace fallar la verificación de recursos.
  Future<void> disposeScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('accounts_menu')));
    await tester.pumpAndSettle();
  }

  testWidgets('muestra el patrimonio y agrupa las cuentas por tipo', (
    tester,
  ) async {
    final seeded = await seedAccounts();
    await pumpScreen(tester);

    expect(find.byKey(const Key('accounts_screen')), findsOneWidget);
    expect(find.byKey(const Key('accounts_summary')), findsOneWidget);
    expect(find.text('Capital'), findsOneWidget);
    expect(find.text('A deber'), findsOneWidget);
    expect(find.text('Balance'), findsOneWidget);
    expect(find.text(r'$ 217,700.00'), findsWidgets);
    expect(find.text(r'$ 50,000.00'), findsWidgets);
    expect(find.text(r'$ 167,700.00'), findsOneWidget);

    expect(find.byKey(const ValueKey('accounts_group_cash')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('accounts_group_account')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('accounts_group_card')), findsOneWidget);
    expect(
      find.byKey(ValueKey('account_row_${seeded.cash.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('account_row_${seeded.bank.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('account_row_${seeded.card.id}')),
      findsOneWidget,
    );
    expect(find.text('Saldo a pagar'), findsOneWidget);
    expect(find.text('Saldo restante'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeScreen(tester);
  });

  testWidgets('crea una cuenta desde el menú y actualiza el patrimonio', (
    tester,
  ) async {
    await seedAccounts();
    await pumpScreen(tester);

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('accounts_menu_add')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account_form_dialog')), findsOneWidget);
    expect(find.text('Nueva cuenta'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('account_name_field')),
      'Nequi',
    );
    await tester.tap(find.byKey(const ValueKey('account_type_account')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('account_initial_balance_field')),
      '100000',
    );
    await tester.tap(find.byKey(const Key('account_form_save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account_form_dialog')), findsNothing);
    expect(find.text('Nequi'), findsOneWidget);
    expect(find.text(r'$ 317,700.00'), findsOneWidget);

    final saved = await accounts.getAccounts();
    final nequi = saved.firstWhere((account) => account.name == 'Nequi');
    expect(nequi.type, FinanceAccountType.account);
    expect(nequi.initialBalance, 100000);
    expect(nequi.currentBalance, 100000);
    expect(tester.takeException(), isNull);
    await disposeScreen(tester);
  });

  testWidgets('edita nombre, tipo y saldo inicial de una cuenta', (
    tester,
  ) async {
    final seeded = await seedAccounts();
    await pumpScreen(tester);

    await tester.tap(find.byKey(ValueKey('account_row_${seeded.bank.id}')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account_form_dialog')), findsOneWidget);
    expect(find.text('Editar cuenta'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('account_name_field')),
      'Bancolombia',
    );
    await tester.enterText(
      find.byKey(const Key('account_initial_balance_field')),
      '300000',
    );
    await tester.tap(find.byKey(const Key('account_form_save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account_form_dialog')), findsNothing);
    expect(find.text('Bancolombia'), findsOneWidget);

    final updated = await accounts.getById(seeded.bank.id);
    expect(updated, isNotNull);
    expect(updated!.name, 'Bancolombia');
    expect(updated.type, FinanceAccountType.account);
    expect(updated.initialBalance, 300000);
    expect(updated.currentBalance, 300000);
    expect(tester.takeException(), isNull);
    await disposeScreen(tester);
  });

  testWidgets('oculta y vuelve a mostrar una cuenta desde el menú', (
    tester,
  ) async {
    final seeded = await seedAccounts();
    await pumpScreen(tester);

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('accounts_menu_visibility')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account_visibility_dialog')), findsOneWidget);
    final bankSwitch = find.byKey(
      ValueKey('account_visibility_${seeded.bank.id}'),
    );
    expect(tester.widget<Switch>(bankSwitch).value, isTrue);

    await tester.tap(bankSwitch);
    await tester.pumpAndSettle();
    expect((await accounts.getById(seeded.bank.id))!.isHidden, isTrue);

    await tester.tap(find.byKey(const Key('account_visibility_done')));
    await tester.pumpAndSettle();

    expect(find.byKey(ValueKey('account_row_${seeded.bank.id}')), findsNothing);
    expect(find.text(r'$ -50,000.00'), findsOneWidget);

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('accounts_menu_visibility')));
    await tester.pumpAndSettle();

    final hiddenSwitch = find.byKey(
      ValueKey('account_visibility_${seeded.bank.id}'),
    );
    expect(tester.widget<Switch>(hiddenSwitch).value, isFalse);
    await tester.tap(hiddenSwitch);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account_visibility_done')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(ValueKey('account_row_${seeded.bank.id}')),
      findsOneWidget,
    );
    expect((await accounts.getById(seeded.bank.id))!.isHidden, isFalse);
    expect(tester.takeException(), isNull);
    await disposeScreen(tester);
  });

  testWidgets('elimina una cuenta vacía con confirmación', (tester) async {
    final seeded = await seedAccounts();
    await pumpScreen(tester);

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('accounts_menu_delete')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account_delete_dialog')), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey('account_delete_button_${seeded.cash.id}')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('account_delete_confirm_dialog')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('account_delete_confirm')));
    await tester.pumpAndSettle();

    expect(await accounts.getById(seeded.cash.id), isNull);
    await tester.tap(find.byKey(const Key('account_delete_done')));
    await tester.pumpAndSettle();

    expect(find.byKey(ValueKey('account_row_${seeded.cash.id}')), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeScreen(tester);
  });

  testWidgets('reordena las cuentas con drag & drop y guarda el orden', (
    tester,
  ) async {
    final seeded = await seedAccounts();
    await pumpScreen(tester);

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('accounts_menu_reorder')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('accounts_reorder_list')), findsOneWidget);

    await tester.drag(
      find.byKey(ValueKey('account_reorder_handle_${seeded.cash.id}')),
      const Offset(0, 160),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('accounts_reorder_done')));
    await tester.pumpAndSettle();

    final ordered = await accounts.getAccounts();
    expect(ordered.first.id, isNot(seeded.cash.id));
    expect(
      ordered.map((account) => account.id).toList(),
      isNot([seeded.cash.id, seeded.bank.id, seeded.card.id]),
    );
    expect(tester.takeException(), isNull);
    await disposeScreen(tester);
  });
}

class _SeededAccounts {
  const _SeededAccounts({
    required this.cash,
    required this.bank,
    required this.card,
  });

  final FinanceAccount cash;
  final FinanceAccount bank;
  final FinanceAccount card;
}
