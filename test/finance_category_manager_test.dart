import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_category_repository.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/screens/category_manager_screen.dart';

void main() {
  late AppDatabase db;
  late FinanceCategoryRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = FinanceCategoryRepository(db);
    await repo.ensureSeeded();
  });

  tearDown(() async {
    await db.close();
  });

  test('reorderCategories actualiza correctamente el sortOrder en base de datos', () async {
    final initialList = await repo.getCategories(type: FinanceCategoryType.expense);
    expect(initialList.length, greaterThanOrEqualTo(3));

    final reversedIds = initialList.map((c) => c.id).toList().reversed.toList();
    await repo.reorderCategories(reversedIds);

    final updatedList = await repo.getCategories(type: FinanceCategoryType.expense);
    expect(updatedList.map((c) => c.id).toList(), equals(reversedIds));
  });

  testWidgets('CategoryManagerScreen muestra lista y permite agregar categoría', (
    tester,
  ) async {
    final List<FinanceCategory> categoriesList = [
      FinanceCategory(
        id: 'cat-1',
        name: 'Transporte',
        type: FinanceCategoryType.expense,
        icon: '🚗',
        color: '#FC784B',
        sortOrder: 0,
        updatedAt: DateTime.now(),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financeCategoriesByTypeProvider.overrideWith(
            (ref, type) => Stream.value(categoriesList),
          ),
          financeCategoryRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: CategoryManagerScreen(type: FinanceCategoryType.expense),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Categoría de gastos'), findsOneWidget);
    expect(find.textContaining('Transporte'), findsOneWidget);

    // Abre diálogo
    await tester.tap(find.byKey(const ValueKey('category_manager_add')));
    await tester.pumpAndSettle();
    expect(find.text('Nueva categoría'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('category_dialog_name')),
      'Cine y Ocio',
    );
    await tester.enterText(
      find.byKey(const ValueKey('category_dialog_icon')),
      '🍿',
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('category_dialog_save')));
    await tester.pumpAndSettle();

    final all = await repo.getCategories(type: FinanceCategoryType.expense);
    expect(all.any((c) => c.name == 'Cine y Ocio'), isTrue);
    expect(tester.takeException(), isNull);
  });
}
