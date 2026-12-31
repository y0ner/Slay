import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sync/sync_service.dart';
import '../features/finance/theme/finance_theme.dart';
import '../widgets/network_status_pill.dart';
import 'finanzas_router.dart';
import 'web_safe_area.dart';

/// Slay Finanzas: el módulo de Finanzas como app propia, pensada para
/// instalarse en la pantalla de inicio del iPhone.
class FinanzasApp extends ConsumerWidget {
  const FinanzasApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncServiceProvider);
    return MaterialApp.router(
      title: 'Finanzas',
      debugShowCheckedModeBanner: false,
      theme: FinanceTheme.dark,
      routerConfig: ref.watch(finanzasRouterProvider),
      builder: (context, child) => WebSafeArea(
        child: Stack(
          children: [
            child ?? const SizedBox.shrink(),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: NetworkStatusPill(),
            ),
          ],
        ),
      ),
    );
  }
}
