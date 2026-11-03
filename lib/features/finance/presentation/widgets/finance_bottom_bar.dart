import 'package:flutter/material.dart';

import '../../theme/finance_theme.dart';

/// Barra de navegación inferior propia de Finanzas.
///
/// Reemplaza la barra de Slay mientras el usuario está en `/finance`:
/// cuatro pestañas con subrayado coral en la activa. La navegación real
/// la resuelve `FinanceShell` con `context.go`.
class FinanceBottomBar extends StatelessWidget {
  const FinanceBottomBar({
    super.key,
    required this.activeTab,
    required this.onSelected,
  });

  final FinanceTab activeTab;
  final ValueChanged<FinanceTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: FinanceColors.card,
        border: Border(
          top: BorderSide(color: FinanceColors.divider, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final tab in FinanceTab.values)
                Expanded(
                  child: _FinanceNavItem(
                    tab: tab,
                    selected: tab == activeTab,
                    onTap: () => onSelected(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinanceNavItem extends StatelessWidget {
  const _FinanceNavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final FinanceTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? FinanceColors.textPrimary
        : FinanceColors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 2.5,
              decoration: BoxDecoration(
                color: selected ? FinanceColors.fab : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 7),
            Icon(
              selected ? tab.selectedIcon : tab.icon,
              size: 21,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              tab.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pestañas del módulo. El orden es el de la barra inferior.
enum FinanceTab {
  transactions(
    path: '/finance/transactions',
    label: 'Trans.',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
  ),
  stats(
    path: '/finance/stats',
    label: 'Estad.',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart,
  ),
  accounts(
    path: '/finance/accounts',
    label: 'Cuentas',
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet,
  ),
  more(
    path: '/finance/more',
    label: 'Más',
    icon: Icons.more_horiz,
    selectedIcon: Icons.more_horiz,
  );

  const FinanceTab({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// Resuelve la pestaña activa a partir de la URL actual.
  static FinanceTab fromLocation(String location) {
    if (location.startsWith('/finance/stats')) return FinanceTab.stats;
    if (location.startsWith('/finance/accounts')) return FinanceTab.accounts;
    if (location.startsWith('/finance/more')) return FinanceTab.more;
    return FinanceTab.transactions;
  }
}
