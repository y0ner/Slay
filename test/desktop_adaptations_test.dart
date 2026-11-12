import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:slay_flutter/data/local/app_database.dart';
import 'package:slay_flutter/features/finance/data/repositories/finance_transaction_repository.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/screens/transaction_form_screen.dart';
import 'package:slay_flutter/features/finance/presentation/widgets/custom_numeric_keypad.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';
import 'package:slay_flutter/features/home/home_shell.dart';

void main() {
  group('Adaptación Linux Desktop en HomeShell NavBar', () {
    testWidgets('En Linux (desktop) los botones ocupan el ancho completo con Expanded', (tester) async {
      try {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;

        tester.view.physicalSize = const Size(1920, 1080);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: HomeShell(
                currentLocation: '/tasks',
                child: SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // En Linux desktop no hay SingleChildScrollView en la barra
        expect(find.byType(SingleChildScrollView), findsNothing);

        // Los botones se expanden ocupando ~320px cada uno en pantalla 1920
        final firstTab = find.ancestor(
          of: find.text('Mi Día'),
          matching: find.byType(Semantics),
        ).first;
        final tabSize = tester.getSize(firstTab);
        expect(tabSize.width, greaterThan(250));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('En Android (móvil) los botones usan SingleChildScrollView horizontal deslizable', (tester) async {
      try {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;

        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: HomeShell(
                currentLocation: '/tasks',
                child: SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // En Android móvil la barra sí tiene SingleChildScrollView horizontal
        expect(find.byType(SingleChildScrollView), findsWidgets);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('Adaptación PC Teclado Físico en Finanzas (Keypad & Formulario)', () {
    testWidgets('CustomNumericKeypad responde a números, punto, borrado y enter del teclado de PC', (tester) async {
      String currentVal = '';
      bool doneCalled = false;
      bool closeCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => CustomNumericKeypad(
                value: currentVal,
                onChanged: (val) => setState(() => currentVal = val),
                onDone: () => doneCalled = true,
                onClose: () => closeCalled = true,
                accentColor: Colors.deepOrange,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enviar teclas físicas de PC: 2, 5, 0, 0
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad0);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();

      expect(currentVal, '2500');

      // Punto decimal
      await tester.sendKeyEvent(LogicalKeyboardKey.period);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.pump();

      expect(currentVal, '2500.5');

      // Backspace
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(currentVal, '2500.');

      // Enter
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(doneCalled, isTrue);

      // Escape
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(closeCalled, isTrue);
    });

    testWidgets('TransactionFormScreen permite escribir el importe directamente con el teclado del PC', (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final cash = FinanceAccount(
        id: 'acc-1',
        name: 'Accounts',
        type: FinanceAccountType.account,
        currentBalance: 500000,
        updatedAt: DateTime.now(),
      );
      final cat = FinanceCategory(
        id: 'cat-1',
        name: 'Gasolina',
        type: FinanceCategoryType.expense,
        color: '#FF6E50',
        updatedAt: DateTime.now(),
      );

      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            financeVisibleAccountsProvider.overrideWith((ref) => Stream.value([cash])),
            financeAllCategoriesProvider.overrideWith((ref) => Stream.value([cat])),
            financeTransactionRepositoryProvider.overrideWithValue(
              FinanceTransactionRepository(db),
            ),
          ],
          child: MaterialApp(
            theme: FinanceTheme.dark,
            home: const TransactionFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Escribir 60000 en el teclado del PC
      await tester.sendKeyEvent(LogicalKeyboardKey.digit6);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();

      // El importe debe reflejar 60,000 en pantalla
      expect(find.text('60,000'), findsOneWidget);
    });
  });
}
