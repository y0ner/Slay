import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/finance_formatters.dart';
import '../../core/finance_period.dart';
import '../../domain/finance_account.dart';
import '../../domain/finance_transaction.dart';
import '../../domain/money.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';
import '../widgets/finance_empty_state.dart';

/// Estadísticas totales: patrimonio de los últimos seis meses y
/// comparativa mensual de ingresos contra gastos.
///
/// El saldo de cada punto se reconstruye desde el saldo actual de las
/// cuentas visibles y se deshacen los movimientos posteriores al cierre
/// del mes. Así el histórico no depende de guardar snapshots mensuales.
class TotalStatsScreen extends ConsumerStatefulWidget {
  const TotalStatsScreen({super.key, this.initialMonth});

  /// Mes de arranque usado por las pruebas. En producción arranca en el
  /// mes actual.
  final DateTime? initialMonth;

  @override
  ConsumerState<TotalStatsScreen> createState() => _TotalStatsScreenState();
}

class _TotalStatsScreenState extends ConsumerState<TotalStatsScreen> {
  late DateTime _anchor;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMonth ?? DateTime.now();
    _anchor = DateTime(initial.year, initial.month);
  }

  void _moveMonth(int delta) {
    setState(() {
      _anchor = DateTime(_anchor.year, _anchor.month + delta);
    });
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/finance/accounts');
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final windowStart = DateTime(_anchor.year, _anchor.month - 5);
    final selectedEnd = DateTime(_anchor.year, _anchor.month + 1);
    final queryEnd = selectedEnd.isAfter(today)
        ? selectedEnd
        : today.add(const Duration(days: 1));
    final range = FinanceDateRange(start: windowStart, endExclusive: queryEnd);

    final accountsAsync = ref.watch(financeVisibleAccountsProvider);
    final transactionsAsync = ref.watch(
      financeRangeTransactionsProvider(range),
    );
    final accounts = accountsAsync.valueOrNull ?? const <FinanceAccount>[];
    final transactions =
        transactionsAsync.valueOrNull ?? const <FinanceTransaction>[];
    final months = _buildMonthlyStats(
      anchor: _anchor,
      accounts: accounts,
      transactions: transactions,
      today: today,
    );
    final selected = months.last;

    return Theme(
      data: FinanceTheme.dark,
      child: Scaffold(
        backgroundColor: FinanceColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _TotalStatsHeader(
                monthLabel: financeMonthYearLabel(_anchor),
                onBack: _goBack,
                onPrevious: () => _moveMonth(-1),
                onNext: () => _moveMonth(1),
              ),
              Expanded(
                child: _buildContent(
                  accountsAsync: accountsAsync,
                  transactionsAsync: transactionsAsync,
                  accounts: accounts,
                  months: months,
                  selected: selected,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent({
    required AsyncValue<List<FinanceAccount>> accountsAsync,
    required AsyncValue<List<FinanceTransaction>> transactionsAsync,
    required List<FinanceAccount> accounts,
    required List<_MonthStats> months,
    required _MonthStats selected,
  }) {
    if ((accountsAsync.isLoading || transactionsAsync.isLoading) &&
        accounts.isEmpty &&
        months.every((month) => month.isEmpty)) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if ((accountsAsync.hasError && !accountsAsync.hasValue) ||
        (transactionsAsync.hasError && !transactionsAsync.hasValue)) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: const [
          FinanceEmptyState(
            icon: Icons.error_outline,
            title: 'No se pudieron cargar las estadísticas',
            message: 'Intenta de nuevo en un momento.',
          ),
        ],
      );
    }

    if (accounts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: const [
          FinanceEmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Aún no hay cuentas visibles',
            message:
                'Crea o muestra una cuenta para reconstruir el histórico '
                'del patrimonio.',
          ),
        ],
      );
    }

    return ListView(
      key: const Key('total_stats_list'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        _BalanceSummary(
          value: selected.balance,
          monthLabel: financeMonthYearLabel(selected.month),
          accountCount: accounts.length,
        ),
        const SizedBox(height: 14),
        _BalanceHistoryCard(months: months),
        const SizedBox(height: 14),
        _MonthlyComparisonCard(months: months),
      ],
    );
  }
}

// ── Cabecera ────────────────────────────────────────────────

class _TotalStatsHeader extends StatelessWidget {
  const _TotalStatsHeader({
    required this.monthLabel,
    required this.onBack,
    required this.onPrevious,
    required this.onNext,
  });

  final String monthLabel;
  final VoidCallback onBack;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 2, 8, 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: FinanceColors.divider)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('total_stats_back'),
                onPressed: onBack,
                tooltip: 'Volver a Cuentas',
                icon: const Icon(Icons.arrow_back_ios_new, size: 17),
              ),
              const SizedBox(width: 2),
              const Expanded(
                child: Text(
                  'Estadísticas totales',
                  style: FinanceTextStyles.screenTitle,
                ),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                key: const Key('total_stats_previous'),
                onPressed: onPrevious,
                tooltip: 'Mes anterior',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left, size: 24),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    monthLabel,
                    key: const Key('total_stats_period_label'),
                    maxLines: 1,
                    style: FinanceTextStyles.sectionTitle.copyWith(
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const Key('total_stats_next'),
                onPressed: onNext,
                tooltip: 'Mes siguiente',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right, size: 24),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceSummary extends StatelessWidget {
  const _BalanceSummary({
    required this.value,
    required this.monthLabel,
    required this.accountCount,
  });

  final double value;
  final String monthLabel;
  final int accountCount;

  @override
  Widget build(BuildContext context) {
    final color = value < 0
        ? FinanceColors.expense
        : FinanceColors.balanceNeutral;

    return Container(
      key: const Key('total_stats_balance'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Saldo',
                style: FinanceTextStyles.metricLabel.copyWith(fontSize: 12),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$monthLabel · $accountCount '
                  '${accountCount == 1 ? 'cuenta' : 'cuentas'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: FinanceTextStyles.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              FinanceFormatters.formatMoney(value),
              maxLines: 1,
              style: FinanceTextStyles.amountLarge.copyWith(
                fontSize: 28,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Histórico de saldo ──────────────────────────────────────

class _BalanceHistoryCard extends StatelessWidget {
  const _BalanceHistoryCard({required this.months});

  final List<_MonthStats> months;

  @override
  Widget build(BuildContext context) {
    final balances = months.map((month) => month.balance).toList();
    final highest = balances.reduce(math.max);
    final lowest = balances.reduce(math.min);
    final maxY = math.max(1000000.0, (highest / 500000).ceil() * 500000.0);
    final minY = math.min(0.0, (lowest / 500000).floor() * 500000.0);

    return Container(
      key: const Key('total_stats_line_card'),
      padding: const EdgeInsets.fromLTRB(10, 13, 10, 9),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Histórico de saldo',
                    style: FinanceTextStyles.sectionTitle,
                  ),
                ),
                Container(
                  width: 14,
                  height: 2,
                  decoration: BoxDecoration(
                    color: FinanceColors.chartCoral,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 5),
                Text('Saldo', style: FinanceTextStyles.muted),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 172,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (months.length - 1).toDouble(),
                minY: minY,
                maxY: maxY,
                clipData: const FlClipData(
                  top: false,
                  bottom: false,
                  left: false,
                  right: false,
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 500000,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: FinanceColors.divider,
                    strokeWidth: 0.5,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 43,
                      interval: 500000,
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Text(
                          _axisValue(value),
                          textAlign: TextAlign.right,
                          style: FinanceTextStyles.muted.copyWith(fontSize: 9),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 25,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        if (index < 0 || index >= months.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            financeMonthShortNames[months[index].month.month -
                                1],
                            style: FinanceTextStyles.muted.copyWith(
                              fontSize: 9.5,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var index = 0; index < months.length; index++)
                        FlSpot(index.toDouble(), months[index].balance),
                    ],
                    isCurved: false,
                    color: FinanceColors.chartCoral,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    belowBarData: BarAreaData(show: false),
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                        radius: 3,
                        color: FinanceColors.chartCoral,
                        strokeWidth: 0,
                      ),
                    ),
                  ),
                ],
              ),
              key: const Key('total_stats_line_chart'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 43, right: 2, top: 2),
            child: Row(
              children: [
                for (final month in months)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _exactMoney(month.balance),
                          maxLines: 1,
                          style: FinanceTextStyles.muted.copyWith(
                            fontSize: 7.5,
                            color: FinanceColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ingresos vs gastos ──────────────────────────────────────

class _MonthlyComparisonCard extends StatelessWidget {
  const _MonthlyComparisonCard({required this.months});

  final List<_MonthStats> months;

  @override
  Widget build(BuildContext context) {
    final highest = months.fold<double>(
      0,
      (value, month) => math.max(value, math.max(month.income, month.expense)),
    );
    final maxY = math.max(250000.0, (highest / 250000).ceil() * 250000.0);
    final interval = maxY / 5;

    return Container(
      key: const Key('total_stats_bar_card'),
      padding: const EdgeInsets.fromLTRB(10, 13, 10, 9),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ingresos vs gastos',
                    style: FinanceTextStyles.sectionTitle,
                  ),
                ),
                const _LegendDot(
                  color: FinanceColors.income,
                  label: 'Ingresos',
                ),
                const SizedBox(width: 10),
                const _LegendDot(color: FinanceColors.expense, label: 'Gastos'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 208,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                minY: 0,
                barTouchData: BarTouchData(enabled: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: FinanceColors.divider,
                    strokeWidth: 0.5,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 43,
                      interval: interval,
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Text(
                          _axisValue(value),
                          textAlign: TextAlign.right,
                          style: FinanceTextStyles.muted.copyWith(fontSize: 9),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 25,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        if (index < 0 || index >= months.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            financeMonthShortNames[months[index].month.month -
                                1],
                            style: FinanceTextStyles.muted.copyWith(
                              fontSize: 9.5,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var index = 0; index < months.length; index++)
                    BarChartGroupData(
                      x: index,
                      barsSpace: 3,
                      barRods: [
                        BarChartRodData(
                          toY: months[index].income,
                          color: FinanceColors.income,
                          width: 7,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2),
                          ),
                        ),
                        BarChartRodData(
                          toY: months[index].expense,
                          color: FinanceColors.expense,
                          width: 7,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              key: const Key('total_stats_bar_chart'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 43, right: 2, top: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final month in months)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Column(
                        children: [
                          _BarValue(
                            value: month.income,
                            color: FinanceColors.income,
                          ),
                          const SizedBox(height: 1),
                          _BarValue(
                            value: month.expense,
                            color: FinanceColors.expense,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: FinanceTextStyles.muted.copyWith(fontSize: 9)),
      ],
    );
  }
}

class _BarValue extends StatelessWidget {
  const _BarValue({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _exactMoney(value),
          maxLines: 1,
          style: FinanceTextStyles.muted.copyWith(fontSize: 7.2, color: color),
        ),
      ),
    );
  }
}

// ── Datos del histórico ─────────────────────────────────────

class _MonthStats {
  const _MonthStats({
    required this.month,
    required this.income,
    required this.expense,
    required this.balance,
  });

  final DateTime month;
  final double income;
  final double expense;
  final double balance;

  bool get isEmpty => income == 0 && expense == 0 && balance == 0;
}

List<_MonthStats> _buildMonthlyStats({
  required DateTime anchor,
  required List<FinanceAccount> accounts,
  required List<FinanceTransaction> transactions,
  required DateTime today,
}) {
  final visibleIds = accounts.map((account) => account.id).toSet();
  final currentTotal = roundMoney(
    accounts.fold<double>(0, (sum, account) => sum + account.currentBalance),
  );
  final visibleTransactions = transactions
      .where((transaction) => _touchesVisible(transaction, visibleIds))
      .toList(growable: false);

  return List.unmodifiable([
    for (var index = 0; index < 6; index++)
      _monthStats(
        month: DateTime(anchor.year, anchor.month - 5 + index),
        currentTotal: currentTotal,
        transactions: visibleTransactions,
        visibleIds: visibleIds,
        today: today,
      ),
  ]);
}

_MonthStats _monthStats({
  required DateTime month,
  required double currentTotal,
  required List<FinanceTransaction> transactions,
  required Set<String> visibleIds,
  required DateTime today,
}) {
  final start = DateTime(month.year, month.month);
  final endExclusive = DateTime(month.year, month.month + 1);
  final isCurrentOrFuture = endExclusive.isAfter(today);

  final balance = isCurrentOrFuture
      ? currentTotal
      : roundMoney(
          currentTotal -
              transactions
                  .where(
                    (transaction) => !transaction.date.isBefore(endExclusive),
                  )
                  .fold<double>(
                    0,
                    (sum, transaction) =>
                        sum + _wealthEffect(transaction, visibleIds),
                  ),
        );

  var income = 0.0;
  var expense = 0.0;
  for (final transaction in transactions) {
    if (transaction.date.isBefore(start) ||
        !transaction.date.isBefore(endExclusive)) {
      continue;
    }
    if (transaction.isIncome) income += transaction.amount;
    if (transaction.isExpense) expense += transaction.amount;
  }

  return _MonthStats(
    month: start,
    income: roundMoney(income),
    expense: roundMoney(expense),
    balance: balance,
  );
}

bool _touchesVisible(
  FinanceTransaction transaction,
  Set<String> visibleAccountIds,
) {
  if (visibleAccountIds.contains(transaction.accountId)) return true;
  final toAccountId = transaction.toAccountId;
  return toAccountId != null && visibleAccountIds.contains(toAccountId);
}

/// Efecto de un movimiento sobre el patrimonio de las cuentas visibles.
///
/// En una transferencia hay que evaluar cada extremo: si el destino está
/// oculto, el monto completo sale del patrimonio visible; si ambos están
/// visibles, el único cambio neto es la comisión.
double _wealthEffect(FinanceTransaction transaction, Set<String> visibleIds) {
  final amount = transaction.amount;
  final fee = transaction.fee;
  return switch (transaction.type) {
    FinanceTransactionType.income => amount,
    FinanceTransactionType.expense => -amount,
    FinanceTransactionType.transfer =>
      (visibleIds.contains(transaction.accountId) ? -amount - fee : 0) +
          (visibleIds.contains(transaction.toAccountId) ? amount : 0),
  };
}

final NumberFormat _axisFormat = NumberFormat('#,##0.#', 'en_US');

String _axisValue(double value) {
  if (value == 0) return '0';
  final sign = value < 0 ? '-' : '';
  final magnitude = value.abs();
  if (magnitude >= 1000) {
    return '$sign${_axisFormat.format(magnitude / 1000)}k';
  }
  return '$sign${magnitude.toStringAsFixed(0)}';
}

String _exactMoney(double value) {
  final formatted = FinanceFormatters.formatMoney(value);
  return formatted.replaceFirst(r'$ ', '');
}
