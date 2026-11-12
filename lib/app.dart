import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/router/app_router.dart';
import 'core/state/logging_out_provider.dart';
import 'core/theme/terminal_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/models/task.dart';
import 'data/repositories/task_repository.dart';
import 'data/sync/sync_service.dart';
import 'notifications/reminder_manager.dart';
import 'widgets/logout_overlay.dart';
import 'widgets/network_status_pill.dart';
import 'widgets/splash_screen.dart';

class SlayApp extends ConsumerStatefulWidget {
  const SlayApp({super.key});

  @override
  ConsumerState<SlayApp> createState() => _SlayAppState();
}

class _SlayAppState extends ConsumerState<SlayApp> {
  /// Splash visible al inicio. Se oculta tras el primer frame + un
  /// mínimo de 800 ms para que la marca tenga tiempo de "presentarse"
  /// y tape el frame negro del cold start.
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) setState(() => _showSplash = false);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeControllerProvider);
    // Inicializa el SyncService en cuanto se monta la app. Es seguro
    // hacerlo acá porque `syncServiceProvider` es lazy: hasta que algo
    // lo lea, no abre DB ni se suscribe a connectivity.
    ref.watch(syncServiceProvider);
    final loggingOut = ref.watch(loggingOutProvider);

    // Red de seguridad: si el _LogoutTile fue destruido por el redirect
    // de GoRouter ANTES de que su finally block pudiera resetear el
    // provider, este listener (que vive en _SlayAppState, por ENCIMA del
    // Navigator) garantiza que el overlay se oculta.
    ref.listen<AsyncValue<AuthState>>(authStateChangesProvider, (prev, next) {
      if (next.valueOrNull?.event == AuthChangeEvent.signedOut) {
        ref.read(loggingOutProvider.notifier).state = false;
      }
    });

    // Recordatorios: cada vez que la lista de tareas cambia (arranque,
    // realtime de Supabase, sync offline), re-programar las alarmas que
    // falten. `syncAllReminders` es idempotente (dedupe por taskId+hora),
    // así que correrlo en cada emisión es barato y repara los casos en
    // que Android/fabricante borró las alarmas (force stop, reinicio en
    // MIUI, etc.). Con ref.listen (no watch) la app NO se rebuilda por
    // esto — sólo corre el callback.
    ref.listen<AsyncValue<List<Task>>>(tasksStreamProvider, (prev, next) {
      final tasks = next.valueOrNull;
      // También con lista vacía: si borraron todo desde otro dispositivo,
      // la poda debe limpiar las alarmas/eventos huérfanos acá.
      if (tasks != null) {
        ReminderManager.instance.syncAllReminders(tasks);
      }
    });

    return MaterialApp.router(
      title: 'Slay',
      debugShowCheckedModeBanner: false,
      theme: TerminalTheme.light,
      darkTheme: TerminalTheme.dark,
      themeMode: toMaterialThemeMode(themeMode),
      routerConfig: router,
      // El `builder` envuelve TODO el árbol del router. Cualquier widget
      // posicionado acá vive por encima del Navigator de GoRouter, así
      // que **sobrevive al redirect post-logout** (cuando el router
      // reemplaza `/settings` → `/login` y destruiría cualquier
      // showDialog sobre su rootNavigator).
      builder: (context, child) => Stack(
        children: [
          // 1) Contenido del router (login, home, etc.).
          child ?? const SizedBox.shrink(),
          // 2) Píldora de estado de red (ya existente).
          const Positioned(top: 0, left: 0, right: 0, child: NetworkStatusPill()),
          // 3) Overlay de logout (sólamente mientras se está cerrando
          //    sesión, antes del redirect).
          if (loggingOut) const Positioned.fill(child: LogoutOverlay()),
          // 4) Splash de arranque (cold start, tapa el frame negro
          //    mientras el router monta la primera ruta).
          if (_showSplash)
            const Positioned.fill(
              child: IgnorePointer(child: SplashScreen()),
            ),
        ],
      ),
    );
  }
}
