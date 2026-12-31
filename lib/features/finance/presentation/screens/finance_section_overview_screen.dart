import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/finance_formatters.dart';
import '../../data/sync/finance_sync_service.dart';
import '../../domain/finance_account.dart';
import '../../domain/finance_category.dart';
import '../../domain/finance_transaction.dart';
import '../../domain/money.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';
import '../finance_standalone.dart';
import '../widgets/finance_empty_state.dart';
import '../widgets/finance_metrics_banner.dart';
import '../widgets/finance_logout_button.dart';

/// Pestañas cuyo contenido consume el shell de la Capa 1.
enum FinanceSection { transactions, stats, accounts, more }

/// Vista read-only de cada pestaña de Finanzas.
///
/// La Capa 1 entrega el shell y la transformación visual. Para no dejar
/// pantallas vacías ni "próximamente", cada pestaña muestra datos reales
/// de la Capa 0 (totales, movimientos recientes, cuentas y categorías).
/// Los formularios, gráficas y CRUD llegan en las capas 2–5.
class FinanceSectionOverviewScreen extends ConsumerWidget {
  const FinanceSectionOverviewScreen({super.key, required this.section});

  final FinanceSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);

    final transactions = ref.watch(financeMonthlyTransactionsProvider(month));
    final accounts = ref.watch(financeVisibleAccountsProvider);
    final categories = ref.watch(financeAllCategoriesProvider);

    return switch (section) {
      FinanceSection.transactions => _TransactionsSection(
        month: month,
        transactions: transactions,
        categories: categories,
      ),
      FinanceSection.stats => _StatsSection(
        month: month,
        transactions: transactions,
      ),
      FinanceSection.accounts => _AccountsSection(accounts: accounts),
      FinanceSection.more => _MoreSection(categories: categories),
    };
  }
}

const EdgeInsets _pagePadding = EdgeInsets.fromLTRB(16, 18, 16, 28);

const List<String> _monthNames = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String _monthLabel(DateTime date) =>
    '${_monthNames[date.month - 1]} ${date.year}';

// ── Transacciones ────────────────────────────────────────────

class _TransactionsSection extends StatelessWidget {
  const _TransactionsSection({
    required this.month,
    required this.transactions,
    required this.categories,
  });

  final DateTime month;
  final AsyncValue<List<FinanceTransaction>> transactions;
  final AsyncValue<List<FinanceCategory>> categories;

  @override
  Widget build(BuildContext context) {
    final list = transactions.valueOrNull ?? const <FinanceTransaction>[];
    final categoryList = categories.valueOrNull ?? const <FinanceCategory>[];
    final totals = _MonthTotals.from(list);

    final children = <Widget>[
      _PageHeading(
        title: 'Transacciones',
        subtitle: 'Resumen de ${_monthLabel(month)}',
      ),
      const SizedBox(height: 16),
      FinanceMetricsBanner(
        metrics: [
          FinanceMetric(
            label: 'Ingresos',
            value: totals.income,
            color: FinanceColors.income,
          ),
          FinanceMetric(
            label: 'Gastos',
            value: totals.expense,
            color: FinanceColors.expense,
          ),
          FinanceMetric(
            label: 'Balance',
            value: totals.balance,
            color: totals.balance < 0
                ? FinanceColors.expense
                : FinanceColors.balanceNeutral,
          ),
        ],
      ),
      const SizedBox(height: 16),
    ];

    if (transactions.isLoading && list.isEmpty) {
      children.add(const _LoadingBlock());
    } else if (transactions.hasError && list.isEmpty) {
      children.add(const _ErrorBlock());
    } else if (list.isEmpty) {
      children.add(
        const FinanceEmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Sin movimientos este mes',
          message:
              'Los movimientos que registres aparecerán acá con su '
              'categoría, cuenta y monto.',
        ),
      );
    } else {
      children
        ..add(const _SectionLabel('Movimientos recientes'))
        ..add(const SizedBox(height: 8))
        ..add(
          _TransactionsCard(
            transactions: list.take(12).toList(growable: false),
            categories: categoryList,
          ),
        );
      if (list.length > 12) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Mostrando 12 de ${list.length} movimientos del mes.',
              style: FinanceTextStyles.muted,
            ),
          ),
        );
      }
    }

    // El FAB de "nuevo movimiento" flota sobre la lista; dejamos aire
    // al final para que no tape el último movimiento.
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
      children: children,
    );
  }
}

class _TransactionsCard extends StatelessWidget {
  const _TransactionsCard({
    required this.transactions,
    required this.categories,
  });

  final List<FinanceTransaction> transactions;
  final List<FinanceCategory> categories;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: FinanceColors.cardBorder, width: 1),
      ),
      child: Column(
        children: [
          for (var i = 0; i < transactions.length; i++) ...[
            _TransactionRow(
              transaction: transactions[i],
              category: _categoryById(categories, transactions[i].categoryId),
            ),
            if (i < transactions.length - 1)
              const Divider(
                height: 1,
                thickness: 0.5,
                indent: 56,
                endIndent: 12,
                color: FinanceColors.divider,
              ),
          ],
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction, required this.category});

  final FinanceTransaction transaction;
  final FinanceCategory? category;

  @override
  Widget build(BuildContext context) {
    final amountColor = switch (transaction.type) {
      FinanceTransactionType.income => FinanceColors.income,
      FinanceTransactionType.expense => FinanceColors.expense,
      FinanceTransactionType.transfer => FinanceColors.textPrimary,
    };

    final title = transaction.isTransfer
        ? 'Transferencia'
        : (category?.name ?? 'Sin categoría');
    final day =
        '${transaction.date.day.toString().padLeft(2, '0')}/'
        '${transaction.date.month.toString().padLeft(2, '0')}';
    final note = transaction.note;
    final subtitle = note == null ? day : '$day · $note';

    return InkWell(
      onTap: () {
        context.push(
          '/finance/transactions/${transaction.id}/edit',
          extra: transaction,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _categoryColor(category).withValues(alpha: 0.16),
              borderRadius: BorderRadius.zero,
            ),
            child: Text(
              category?.icon ?? (transaction.isTransfer ? '⇄' : '•'),
              style: const TextStyle(fontSize: 16, color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FinanceTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FinanceTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            FinanceFormatters.formatMoney(transaction.amount),
            style: FinanceTextStyles.amount.copyWith(color: amountColor),
          ),
        ],
      ),
    ),
  );
}
}

// ── Estadísticas ─────────────────────────────────────────────

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.month, required this.transactions});

  final DateTime month;
  final AsyncValue<List<FinanceTransaction>> transactions;

  @override
  Widget build(BuildContext context) {
    final list = transactions.valueOrNull ?? const <FinanceTransaction>[];
    final totals = _MonthTotals.from(list);
    final incomeCount = list.where((t) => t.isIncome).length;
    final expenseCount = list.where((t) => t.isExpense).length;
    final usedCategories = list
        .where((t) => t.categoryId != null)
        .map((t) => t.categoryId!)
        .toSet()
        .length;
    final averageExpense = expenseCount == 0
        ? 0.0
        : roundMoney(totals.expense / expenseCount);

    final children = <Widget>[
      _PageHeading(
        title: 'Estadísticas',
        subtitle: 'Ingresos y gastos de ${_monthLabel(month)}',
      ),
      const SizedBox(height: 16),
      FinanceMetricsBanner(
        metrics: [
          FinanceMetric(
            label: 'Ingresos',
            value: totals.income,
            color: FinanceColors.income,
          ),
          FinanceMetric(
            label: 'Gastos',
            value: totals.expense,
            color: FinanceColors.expense,
          ),
          FinanceMetric(
            label: 'Balance',
            value: totals.balance,
            color: totals.balance < 0
                ? FinanceColors.expense
                : FinanceColors.balanceNeutral,
          ),
        ],
      ),
      const SizedBox(height: 16),
    ];

    if (transactions.isLoading && list.isEmpty) {
      children.add(const _LoadingBlock());
    } else if (transactions.hasError && list.isEmpty) {
      children.add(const _ErrorBlock());
    } else if (list.isEmpty) {
      children.add(
        const FinanceEmptyState(
          icon: Icons.bar_chart_outlined,
          title: 'Sin datos para analizar',
          message:
              'Cuando registres movimientos verás acá sus totales '
              'por período.',
        ),
      );
    } else {
      children
        ..add(const _SectionLabel('Resumen del período'))
        ..add(const SizedBox(height: 8))
        ..add(
          _InfoCard(
            rows: [
              _InfoRow(label: 'Movimientos totales', value: '${list.length}'),
              _InfoRow(label: 'Movimientos de ingreso', value: '$incomeCount'),
              _InfoRow(label: 'Movimientos de gasto', value: '$expenseCount'),
              _InfoRow(label: 'Categorías usadas', value: '$usedCategories'),
              _InfoRow(
                label: 'Promedio por gasto',
                value: FinanceFormatters.formatMoney(averageExpense),
              ),
            ],
          ),
        );
    }

    return ListView(padding: _pagePadding, children: children);
  }
}

// ── Cuentas ──────────────────────────────────────────────────

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({required this.accounts});

  final AsyncValue<List<FinanceAccount>> accounts;

  @override
  Widget build(BuildContext context) {
    final list = accounts.valueOrNull ?? const <FinanceAccount>[];
    var capital = 0.0;
    var debt = 0.0;
    for (final account in list) {
      if (account.currentBalance >= 0) {
        capital += account.currentBalance;
      } else {
        debt += -account.currentBalance;
      }
    }
    capital = roundMoney(capital);
    debt = roundMoney(debt);
    final balance = roundMoney(capital - debt);

    final children = <Widget>[
      const _PageHeading(
        title: 'Cuentas',
        subtitle: 'Tu patrimonio en pesos colombianos',
      ),
      const SizedBox(height: 16),
      FinanceMetricsBanner(
        metrics: [
          FinanceMetric(
            label: 'Capital',
            value: capital,
            color: FinanceColors.income,
          ),
          FinanceMetric(
            label: 'A deber',
            value: debt,
            color: FinanceColors.expense,
          ),
          FinanceMetric(
            label: 'Balance',
            value: balance,
            color: balance < 0
                ? FinanceColors.expense
                : FinanceColors.balanceNeutral,
          ),
        ],
      ),
      const SizedBox(height: 16),
    ];

    if (accounts.isLoading && list.isEmpty) {
      children.add(const _LoadingBlock());
    } else if (accounts.hasError && list.isEmpty) {
      children.add(const _ErrorBlock());
    } else if (list.isEmpty) {
      children.add(
        const FinanceEmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Aún no hay cuentas',
          message:
              'Las cuentas de efectivo, banco o tarjeta que crees '
              'aparecerán acá con su saldo.',
        ),
      );
    } else {
      children.addAll(_accountGroups(list));
    }

    return ListView(padding: _pagePadding, children: children);
  }
}

List<Widget> _accountGroups(List<FinanceAccount> accounts) {
  final widgets = <Widget>[];
  for (final type in FinanceAccountType.values) {
    final group = accounts.where((a) => a.type == type).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (group.isEmpty) continue;

    widgets
      ..add(_SectionLabel(_accountTypeLabel(type)))
      ..add(const SizedBox(height: 8));
    for (final account in group) {
      widgets.add(_AccountRow(account: account));
    }
    widgets.add(const SizedBox(height: 10));
  }
  return widgets;
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account});

  final FinanceAccount account;

  @override
  Widget build(BuildContext context) {
    final balanceColor = account.currentBalance < 0
        ? FinanceColors.expense
        : (account.currentBalance == 0
              ? FinanceColors.textSecondary
              : FinanceColors.income);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: FinanceColors.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          Icon(
            _accountTypeIcon(account.type),
            size: 20,
            color: FinanceColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              account.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FinanceTextStyles.body.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            FinanceFormatters.formatMoney(account.currentBalance),
            style: FinanceTextStyles.amount.copyWith(color: balanceColor),
          ),
        ],
      ),
    );
  }
}

String _accountTypeLabel(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => 'Efectivo',
  FinanceAccountType.account => 'Cuentas',
  FinanceAccountType.card => 'Tarjetas',
};

IconData _accountTypeIcon(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => Icons.payments_outlined,
  FinanceAccountType.account => Icons.account_balance_outlined,
  FinanceAccountType.card => Icons.credit_card_outlined,
};

// ── Más ──────────────────────────────────────────────────────

class _MoreSection extends ConsumerWidget {
  const _MoreSection({required this.categories});

  final AsyncValue<List<FinanceCategory>> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncStatus =
        ref.watch(financeSyncStatusProvider).valueOrNull ??
        const FinanceSyncStatus.disabled();
    final syncService = ref.watch(financeSyncServiceProvider);
    final standalone = ref.watch(financeStandaloneProvider);
    final list = categories.valueOrNull;
    final incomeCount = list
        ?.where((c) => c.type == FinanceCategoryType.income)
        .length;
    final expenseCount = list
        ?.where((c) => c.type == FinanceCategoryType.expense)
        .length;

    return ListView(
      padding: _pagePadding,
      children: [
        _PageHeading(
          title: 'Más',
          subtitle: standalone
              ? 'Tu cuenta y tus datos'
              : 'Opciones del módulo de Finanzas',
        ),
        const SizedBox(height: 16),
        _SyncCard(status: syncStatus, onSync: syncService?.syncNow),
        const SizedBox(height: 16),
        _InfoCard(
          rows: [
            _InfoRow(
              label: 'Categorías de ingreso',
              value: incomeCount?.toString() ?? '—',
            ),
            _InfoRow(
              label: 'Categorías de gasto',
              value: expenseCount?.toString() ?? '—',
            ),
            const _InfoRow(label: 'Moneda', value: 'COP · Peso colombiano'),
            const _InfoRow(
              label: 'Datos',
              value: 'Sincronizados con tu cuenta',
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: standalone
              ? const FinanceLogoutButton()
              : OutlinedButton.icon(
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.arrow_back_ios_new, size: 14),
                  label: const Text('Volver a Slay'),
                ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            standalone
                ? 'Slay Finanzas'
                : 'Módulo de finanzas personales de Slay.',
            style: FinanceTextStyles.muted,
          ),
        ),
      ],
    );
  }
}

// ── Piezas compartidas ───────────────────────────────────────

class _SyncCard extends StatelessWidget {
  const _SyncCard({required this.status, required this.onSync});

  final FinanceSyncStatus status;
  final Future<void> Function()? onSync;

  @override
  Widget build(BuildContext context) {
    final disabled = status.phase == FinanceSyncPhase.disabled;
    final syncing = status.phase == FinanceSyncPhase.syncing;

    return Container(
      key: const Key('finance_sync_card'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: FinanceColors.cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                disabled
                    ? Icons.cloud_off_outlined
                    : (status.isOnline
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined),
                size: 20,
                color: status.phase == FinanceSyncPhase.error
                    ? FinanceColors.expense
                    : FinanceColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _syncTitle(status.phase),
                      style: FinanceTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(_syncDetail(status), style: FinanceTextStyles.caption),
                  ],
                ),
              ),
              if (syncing)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          if (status.phase == FinanceSyncPhase.error &&
              status.lastError != null) ...[
            const SizedBox(height: 8),
            Text(
              status.lastError!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: FinanceTextStyles.caption.copyWith(
                color: FinanceColors.expense,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('finance_sync_now'),
              onPressed: disabled || syncing || onSync == null ? null : onSync,
              icon: const Icon(Icons.sync, size: 16),
              label: Text(syncing ? 'Sincronizando…' : 'Sincronizar ahora'),
            ),
          ),
        ],
      ),
    );
  }

  static String _syncTitle(FinanceSyncPhase phase) => switch (phase) {
    FinanceSyncPhase.disabled => 'Sincronización no configurada',
    FinanceSyncPhase.idle => 'Sincronización',
    FinanceSyncPhase.syncing => 'Sincronizando',
    FinanceSyncPhase.synced => 'Sincronizado',
    FinanceSyncPhase.error => 'No se pudo sincronizar',
  };

  static String _syncDetail(FinanceSyncStatus status) {
    if (status.phase == FinanceSyncPhase.disabled) {
      return 'Los datos se guardan solo en este dispositivo.';
    }
    if (status.phase == FinanceSyncPhase.syncing) {
      return 'Enviando y recibiendo cambios…';
    }

    final parts = <String>[];
    if (status.pendingCount > 0) {
      parts.add(
        '${status.pendingCount} '
        '${status.pendingCount == 1 ? 'operación pendiente' : 'operaciones pendientes'}',
      );
    }
    if (!status.isOnline) parts.add('Sin conexión');
    final last = status.lastSyncedAt;
    if (last != null) {
      final day = last.day.toString().padLeft(2, '0');
      final month = last.month.toString().padLeft(2, '0');
      final hour = last.hour.toString().padLeft(2, '0');
      final minute = last.minute.toString().padLeft(2, '0');
      parts.add('Última: $day/$month $hour:$minute');
    }
    if (parts.isEmpty) return 'Todos los cambios están al día.';
    return parts.join(' · ');
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: FinanceTextStyles.screenTitle),
        const SizedBox(height: 3),
        Text(subtitle, style: FinanceTextStyles.caption),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: FinanceTextStyles.muted.copyWith(
        letterSpacing: 0.8,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _InfoRow {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<_InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: FinanceColors.cardBorder, width: 1),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].label,
                      style: FinanceTextStyles.body.copyWith(
                        color: FinanceColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    rows[i].value,
                    textAlign: TextAlign.right,
                    style: FinanceTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1)
              const Divider(
                height: 0.5,
                thickness: 0.5,
                color: FinanceColors.divider,
              ),
          ],
        ],
      ),
    );
  }
}

class _LoadingBlock extends StatelessWidget {
  const _LoadingBlock();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock();

  @override
  Widget build(BuildContext context) {
    return const FinanceEmptyState(
      icon: Icons.error_outline,
      title: 'No se pudieron cargar los datos',
      message: 'Intenta de nuevo en un momento.',
    );
  }
}

class _MonthTotals {
  const _MonthTotals({required this.income, required this.expense});

  factory _MonthTotals.from(List<FinanceTransaction> transactions) {
    var income = 0.0;
    var expense = 0.0;
    for (final transaction in transactions) {
      if (transaction.type == FinanceTransactionType.income) {
        income += transaction.amount;
      } else if (transaction.type == FinanceTransactionType.expense) {
        expense += transaction.amount;
      }
    }
    return _MonthTotals(
      income: roundMoney(income),
      expense: roundMoney(expense),
    );
  }

  final double income;
  final double expense;

  double get balance => roundMoney(income - expense);
}

FinanceCategory? _categoryById(
  List<FinanceCategory> categories,
  String? categoryId,
) {
  if (categoryId == null) return null;
  for (final category in categories) {
    if (category.id == categoryId) return category;
  }
  return null;
}

Color _categoryColor(FinanceCategory? category) {
  final hex = category?.color;
  if (hex == null) return FinanceColors.chartCoral;
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  if (value == null) return FinanceColors.chartCoral;
  return Color(0xFF000000 | value);
}
