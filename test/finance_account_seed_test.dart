import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_account_repository.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';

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

  test('siembra Efectivo, Banco y Tarjeta una sola vez', () async {
    await accounts.ensureSeeded();

    final seeded = await accounts.getAccounts();
    expect(seeded.length, 3);
    expect(
      seeded.map((account) => account.name),
      containsAll(<String>['Efectivo', 'Banco', 'Tarjeta']),
    );
    expect(
      seeded.map((account) => account.type),
      containsAll(FinanceAccountType.values),
    );
    expect(seeded.every((account) => account.currentBalance == 0), isTrue);

    await accounts.ensureSeeded();
    expect((await accounts.getAccounts()).length, 3);
  });

  test('no siembra cuentas si el usuario ya tiene una', () async {
    final existing = await accounts.createAccount(
      name: 'Bancolombia',
      type: FinanceAccountType.account,
      initialBalance: 500000,
    );

    await accounts.ensureSeeded();

    final list = await accounts.getAccounts();
    expect(list.length, 1);
    expect(list.single.id, existing.id);
    expect(list.single.name, 'Bancolombia');
  });
}
