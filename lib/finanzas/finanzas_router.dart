import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router/app_router.dart';
import '../features/auth/login_screen.dart';
import '../features/finance/domain/finance_transaction.dart';
import '../features/finance/presentation/finance_shell.dart';
import '../features/finance/presentation/screens/accounts_screen.dart';
import '../features/finance/presentation/screens/finance_section_overview_screen.dart';
import '../features/finance/presentation/screens/stats_screen.dart';
import '../features/finance/presentation/screens/total_stats_screen.dart';
import '../features/finance/presentation/screens/transaction_form_screen.dart';
import '../features/finance/presentation/screens/transactions_screen.dart';

const financeHomePath = '/finance/transactions';

/// Redirección de la app: sin sesión, al login; con sesión, a Finanzas.
String? finanzasRedirect({required bool signedIn, required String location}) {
  if (!signedIn) return location == '/login' ? null : '/login';
  return location.startsWith('/finance/') ? null : financeHomePath;
}

/// Rutas de Slay Finanzas. Conserva los mismos paths que usa Slay porque
/// las pantallas navegan con ellos.
final finanzasRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(supabaseClientProvider).auth;
  final refresh = _SessionListenable(ref);
  ref.onDispose(refresh.dispose);

  NoTransitionPage<void> tab(Widget child) => NoTransitionPage(child: child);

  return GoRouter(
    initialLocation: financeHomePath,
    refreshListenable: refresh,
    redirect: (_, state) => finanzasRedirect(
      signedIn: auth.currentSession != null,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: '/', redirect: (_, __) => financeHomePath),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      ShellRoute(
        builder: (_, state, child) =>
            FinanceShell(currentLocation: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: financeHomePath,
            pageBuilder: (_, __) => tab(const TransactionsScreen()),
          ),
          GoRoute(
            path: '/finance/stats',
            pageBuilder: (_, __) => tab(const StatsScreen()),
          ),
          GoRoute(
            path: '/finance/accounts',
            pageBuilder: (_, __) => tab(const AccountsScreen()),
          ),
          GoRoute(
            path: '/finance/more',
            pageBuilder: (_, __) => tab(
              const FinanceSectionOverviewScreen(section: FinanceSection.more),
            ),
          ),
        ],
      ),
      // Los movimientos viajan en `extra`; al recargar la página se pierde y
      // el formulario los busca por id.
      GoRoute(
        path: '/finance/transactions/new',
        builder: (_, state) => TransactionFormScreen(
          initialTransaction: _transactionOf(state.extra),
        ),
      ),
      GoRoute(
        path: '/finance/transactions/:id/edit',
        builder: (_, state) => TransactionFormScreen(
          transactionId: state.pathParameters['id'],
          initialTransaction: _transactionOf(state.extra),
        ),
      ),
      GoRoute(
        path: '/finance/stats/total',
        builder: (_, __) => const TotalStatsScreen(),
      ),
    ],
  );
});

FinanceTransaction? _transactionOf(Object? extra) =>
    extra is FinanceTransaction ? extra : null;

class _SessionListenable extends ChangeNotifier {
  _SessionListenable(Ref ref) {
    ref.listen(authStateChangesProvider, (_, __) => notifyListeners());
  }
}
