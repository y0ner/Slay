import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/about/about_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/calendar/calendar_screen.dart';
import '../../features/finance/domain/finance_transaction.dart';
import '../../features/finance/presentation/finance_shell.dart';
import '../../features/finance/presentation/screens/accounts_screen.dart';
import '../../features/finance/presentation/screens/finance_section_overview_screen.dart';
import '../../features/finance/presentation/screens/stats_screen.dart';
import '../../features/finance/presentation/screens/total_stats_screen.dart';
import '../../features/finance/presentation/screens/transaction_form_screen.dart';
import '../../features/finance/presentation/screens/transactions_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/my_day/my_day_screen.dart';
import '../../features/pomodoro/pomodoro_screen.dart';
import '../../features/settings/completed_tasks_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/subtasks/subtask_list_screen.dart';
import '../../features/tasks/category_list_screen.dart';
import '../../features/tasks/task_list_screen.dart';

/// Proveedor del cliente de Supabase (es un singleton provisto por el paquete,
/// pero lo envolvemos para que los consumers no importen directamente).
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Stream de cambios de sesión. Se reconstruye el router ante cambios.
final authStateChangesProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(supabaseClientProvider).auth.onAuthStateChange,
);

/// Usuario actual (o null si no hay sesión).
final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateChangesProvider);
  return ref.watch(supabaseClientProvider).auth.currentUser;
});

/// Estado de auth simplificado para guards.
final isAuthenticatedProvider = Provider<bool>(
  (ref) => ref.watch(currentUserProvider) != null,
);

/// Router de la aplicación. Redirige a /login si no hay sesión.
final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(supabaseClientProvider).auth;

  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) {
      final session = auth.currentSession;
      final loggingIn = state.matchedLocation == '/login';
      if (session == null && !loggingIn) return '/login';
      if (session != null && loggingIn) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),

      // ── Shell con BottomNavigationBar ───────────────────
      ShellRoute(
        builder: (context, state, child) =>
            // FIX bug FAB v2: `state.matchedLocation` queda STALE
            // (devuelve el path del padre sin el parámetro) cuando se
            // navega con `context.push` a una sub-ruta del shell. Eso
            // hacía que el FAB en /tasks/:id evaluara `currentLocation
            // == '/tasks'` (igual al padre) y abriera el editor de
            // categorías en vez de QuickAddDialog.
            //
            // `state.uri.path` y `state.fullPath` SÍ se actualizan
            // correctamente con push (test `fab_diag_test.dart` lo
            // confirma). Usamos `state.uri.path` porque es la URI
            // completa normalizada de la ruta activa.
            HomeShell(currentLocation: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, __) => const NoTransitionPage(child: MyDayScreen()),
          ),
          GoRoute(
            path: '/tasks',
            pageBuilder: (_, __) => const NoTransitionPage(child: CategoryListScreen()),
          ),
          GoRoute(
            path: '/tasks/:categoryId',
            builder: (_, state) => TaskListScreen(
              categoryId: state.pathParameters['categoryId']!,
            ),
          ),
          GoRoute(
            path: '/pomodoro',
            // El preselect de "Enviar a foco" (⏱) NO viaja por query
            // params: viaja por `pendingFocusTaskProvider` — ver
            // focus_controller.dart. Con query params el State de la
            // pantalla y el ciclo de rebuild del shell se comían la
            // señal silenciosamente en device.
            builder: (_, __) => const PomodoroScreen(),
          ),
          GoRoute(
            path: '/calendar',
            pageBuilder: (_, __) => const NoTransitionPage(child: CalendarScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (_, __) => const NoTransitionPage(child: SettingsScreen()),
          ),
        ],
      ),

      // ── Shell de Finanzas (fuera del shell de Slay) ────
      // Tema oscuro propio, barra inferior de 4 pestañas y botón
      // "Volver a Slay". Al no estar anidado en el ShellRoute de Slay,
      // la barra de Mi Día/Tareas/etc. desaparece por completo.
      ShellRoute(
        builder: (context, state, child) => FinanceShell(
          currentLocation: state.uri.path,
          child: child,
        ),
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

      // Formulario de transacción: pantalla completa, fuera del shell
      // para que el teclado numérico y el header propios no compartan
      // espacio con la barra de 4 pestañas. Soporta alta y edición.
      GoRoute(
        path: '/finance/transactions/new',
        builder: (_, state) => TransactionFormScreen(
          initialTransaction: state.extra as FinanceTransaction?,
        ),
      ),
      GoRoute(
        path: '/finance/transactions/:id/edit',
        builder: (_, state) => TransactionFormScreen(
          transactionId: state.pathParameters['id'],
          initialTransaction: state.extra as FinanceTransaction?,
        ),
      ),

      // Estadísticas totales: pantalla completa, fuera del shell, con su
      // propio botón de retorno a Cuentas.
      GoRoute(
        path: '/finance/stats/total',
        builder: (_, __) => const TotalStatsScreen(),
      ),

      // ── Pantallas modales (fuera del shell) ────────────
      GoRoute(
        path: '/subtasks/:taskId',
        builder: (_, state) => SubTaskListScreen(
          taskId: state.pathParameters['taskId']!,
        ),
      ),
      GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
      GoRoute(
        path: '/settings/completed',
        builder: (_, __) => const CompletedTasksScreen(),
      ),
    ],
  );
});

/// Listenable que notifica al router cada vez que cambia la sesión.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen(authStateChangesProvider, (_, __) => notifyListeners());
  }
}
