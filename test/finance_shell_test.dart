import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:slay_flutter/core/theme/terminal_theme.dart';
import 'package:slay_flutter/features/finance/domain/finance_account.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';
import 'package:slay_flutter/features/finance/domain/finance_transaction.dart';
import 'package:slay_flutter/features/finance/presentation/finance_providers.dart';
import 'package:slay_flutter/features/finance/presentation/finance_shell.dart';
import 'package:slay_flutter/features/finance/presentation/screens/accounts_screen.dart';
import 'package:slay_flutter/features/finance/presentation/screens/finance_section_overview_screen.dart';
import 'package:slay_flutter/features/finance/presentation/screens/stats_screen.dart';
import 'package:slay_flutter/features/finance/presentation/screens/transactions_screen.dart';
import 'package:slay_flutter/features/finance/theme/finance_theme.dart';
import 'package:slay_flutter/features/home/home_shell.dart';

void main() {

  GoRouter financeRouter() {
    return GoRouter(
      initialLocation: '/finance',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) =>
              const Scaffold(body: Center(child: Text('Mi Día'))),
        ),
        ShellRoute(
          builder: (context, state, child) =>
              FinanceShell(currentLocation: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: '/finance',
              pageBuilder: (_, __) => const NoTransitionPage(
                child: TransactionsScreen(),
              ),
            ),
            GoRoute(
              path: '/finance/transactions',
              pageBuilder: (_, __) => const NoTransitionPage(
                child: TransactionsScreen(),
              ),
            ),
            GoRoute(
              path: '/finance/stats',
              pageBuilder: (_, __) => const NoTransitionPage(
                child: StatsScreen(),
              ),
            ),
            GoRoute(
              path: '/finance/accounts',
              pageBuilder: (_, __) => const NoTransitionPage(
                child: AccountsScreen(),
              ),
            ),
            GoRoute(
              path: '/finance/more',
              pageBuilder: (_, __) => const NoTransitionPage(
                child: FinanceSectionOverviewScreen(
                  section: FinanceSection.more,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  testWidgets('finance shell aplica el tema y navega entre las 4 pestañas', (
    tester,
  ) async {
    final router = financeRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        // La navegación no debe depender de Drift: los streams reales
        // agendan timers al cancelarse y ensucian el teardown del test.
        // La persistencia ya está cubierta por los tests de la Capa 0.
        overrides: [
          financeMonthlyTransactionsProvider.overrideWith(
            (ref, month) => Stream.value(const <FinanceTransaction>[]),
          ),
          financeVisibleAccountsProvider.overrideWith(
            (ref) => Stream.value(const <FinanceAccount>[]),
          ),
          financeAllAccountsProvider.overrideWith(
            (ref) => Stream.value(const <FinanceAccount>[]),
          ),
          financeAllCategoriesProvider.overrideWith(
            (ref) => Stream.value(const <FinanceCategory>[]),
          ),
          financeRangeTransactionsProvider.overrideWith(
            (ref, range) => Stream.value(const <FinanceTransaction>[]),
          ),
        ],
        child: MaterialApp.router(
          theme: TerminalTheme.light,
          routerConfig: router,
        ),
      ),
    );

    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }

    expect(find.text('Volver a Slay'), findsOneWidget);
    expect(find.text('Trans.'), findsOneWidget);
    expect(find.text('Estad.'), findsOneWidget);
    expect(find.text('Cuentas'), findsOneWidget);
    expect(find.text('Más'), findsOneWidget);
    expect(find.text('Diario'), findsOneWidget);
    expect(find.text('Calendario'), findsOneWidget);
    expect(find.text('Mensual'), findsOneWidget);

    final navContext = tester.element(find.text('Trans.'));
    expect(
      Theme.of(navContext).scaffoldBackgroundColor,
      FinanceColors.background,
    );

    await tester.tap(find.text('Estad.'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('stats_screen')), findsOneWidget);

    await tester.tap(find.text('Cuentas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Capital'), findsOneWidget);
    expect(find.text('Tu patrimonio en pesos colombianos'), findsOneWidget);
    expect(find.byKey(const Key('accounts_stats')), findsOneWidget);
    expect(find.byKey(const Key('accounts_menu')), findsOneWidget);

    await tester.tap(find.text('Más'));
    await tester.pump();
    expect(find.text('Categorías de ingreso'), findsOneWidget);

    // En "Más" hay dos botones de salida (header y cuerpo): el header
    // es el primero del árbol.
    await tester.tap(find.text('Volver a Slay').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Mi Día'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeShell agrega la pestaña Finanzas sin desbordarse', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: HomeShell(currentLocation: '/', child: SizedBox.shrink()),
      ),
    );
    await tester.pump();

    expect(find.text('Finanzas', skipOffstage: false), findsOneWidget);
    expect(find.text('Ajustes', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
