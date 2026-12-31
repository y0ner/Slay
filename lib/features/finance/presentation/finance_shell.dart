import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/sync/finance_sync_service.dart';
import '../theme/finance_theme.dart';
import 'finance_standalone.dart';
import 'widgets/finance_bottom_bar.dart';

/// Shell inmersivo del módulo de Finanzas.
///
/// Vive FUERA del `ShellRoute` de Slay: al montarse oculta la barra
/// inferior de tareas y aplica `FinanceTheme` solo a este subárbol. Por
/// eso el botón "Volver a Slay" puede regresar a `/` sin arrastrar la
/// paleta oscura.
class FinanceShell extends ConsumerStatefulWidget {
  const FinanceShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  @override
  ConsumerState<FinanceShell> createState() => _FinanceShellState();
}

class _FinanceShellState extends ConsumerState<FinanceShell> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Al volver a la app se traen los cambios hechos en otros dispositivos.
    _lifecycle = AppLifecycleListener(onResume: _syncInBackground);
    // Al entrar a Finanzas se intenta una sincronización en segundo plano.
    // Si no hay Supabase configurado, el provider es null y no se toca red.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncInBackground();
    });
  }

  void _syncInBackground() {
    final service = ref.read(financeSyncServiceProvider);
    if (service != null) unawaited(service.syncNow());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = FinanceTab.fromLocation(widget.currentLocation);

    return Theme(
      data: FinanceTheme.dark,
      child: Scaffold(
        backgroundColor: FinanceColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (!ref.watch(financeStandaloneProvider)) const _FinanceHeader(),
              Expanded(child: widget.child),
            ],
          ),
        ),
        bottomNavigationBar: FinanceBottomBar(
          activeTab: activeTab,
          onSelected: (tab) {
            if (tab == activeTab) return;
            context.go(tab.path);
          },
        ),
        floatingActionButton: activeTab == FinanceTab.transactions
            ? FloatingActionButton(
                key: const Key('finance_add_transaction'),
                tooltip: 'Nuevo movimiento',
                backgroundColor: FinanceColors.fab,
                foregroundColor: Colors.white,
                onPressed: () => context.push('/finance/transactions/new'),
                child: const Icon(Icons.add),
              )
            : null,
      ),
    );
  }
}

class _FinanceHeader extends StatelessWidget {
  const _FinanceHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
      decoration: const BoxDecoration(
        color: FinanceColors.background,
        border: Border(
          bottom: BorderSide(color: FinanceColors.divider, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.arrow_back_ios_new, size: 14),
            label: const Text('Volver a Slay'),
            style: TextButton.styleFrom(
              foregroundColor: FinanceColors.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.account_balance_wallet,
            size: 17,
            color: FinanceColors.income,
          ),
          const SizedBox(width: 6),
          const Text('Finanzas', style: FinanceTextStyles.sectionTitle),
        ],
      ),
    );
  }
}
