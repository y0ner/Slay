import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/finance_formatters.dart';
import '../../core/finance_period.dart';
import '../../domain/finance_category.dart';
import '../../domain/finance_transaction.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';
import '../widgets/finance_empty_state.dart';

/// Estadísticas por categoría de un período.
///
/// La pantalla comparte un único rango de fechas entre las pestañas de
/// Ingresos y Gastos. Al cambiar de pestaña no se vuelve a consultar la
/// base: solo se recalcula el reparto sobre los movimientos ya cargados.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key, this.initialDate});

  /// Fecha de arranque usada por las pruebas. En producción arranca en el
  /// mes actual.
  final DateTime? initialDate;

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  late DateTime _anchor;
  _StatsPeriod _period = _StatsPeriod.monthly;
  DateTimeRange? _customRange;
  _StatsMode _mode = _StatsMode.income;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate ?? DateTime.now();
    _anchor = DateTime(initial.year, initial.month, initial.day);
  }

  FinanceDateRange get _range {
    final start = _periodStart(_period, _anchor);
    final end = switch (_period) {
      _StatsPeriod.weekly => start.add(const Duration(days: 7)),
      _StatsPeriod.monthly => DateTime(start.year, start.month + 1),
      _StatsPeriod.yearly => DateTime(start.year + 1),
      _StatsPeriod.custom =>
        _customRange == null
            ? DateTime(start.year, start.month + 1)
            : DateTime(
                _customRange!.end.year,
                _customRange!.end.month,
                _customRange!.end.day + 1,
              ),
    };
    return FinanceDateRange(start: start, endExclusive: end);
  }

  String get _periodLabel {
    final range = _range;
    switch (_period) {
      case _StatsPeriod.weekly:
        final endInclusive = range.endExclusive.subtract(
          const Duration(days: 1),
        );
        final years = range.start.year == endInclusive.year
            ? '${range.start.year}'
            : '${range.start.year}/${endInclusive.year}';
        return '${financeWeekRangeLabel(range.start, endInclusive)} $years';
      case _StatsPeriod.monthly:
        return financeMonthYearLabel(range.start);
      case _StatsPeriod.yearly:
        return '${range.start.year}';
      case _StatsPeriod.custom:
        final endInclusive = range.endExclusive.subtract(
          const Duration(days: 1),
        );
        return '${_shortDate(range.start)} ~ ${_shortDate(endInclusive)}';
    }
  }

  void _selectPeriod(_StatsPeriod period) {
    if (period == _period) return;
    if (period == _StatsPeriod.custom) {
      _pickCustomRange();
      return;
    }
    setState(() {
      _period = period;
      _anchor = _periodStart(period, _anchor);
    });
  }

  void _movePeriod(int delta) {
    if (_period == _StatsPeriod.custom) {
      final range = _range;
      final days = range.endExclusive
          .difference(range.start)
          .inDays
          .clamp(1, 3660);
      setState(() {
        _anchor = _anchor.add(Duration(days: days * delta));
        final custom = _customRange;
        if (custom != null) {
          _customRange = DateTimeRange(
            start: custom.start.add(Duration(days: days * delta)),
            end: custom.end.add(Duration(days: days * delta)),
          );
        }
      });
      return;
    }

    setState(() {
      _anchor = switch (_period) {
        _StatsPeriod.weekly => _anchor.add(Duration(days: 7 * delta)),
        _StatsPeriod.monthly => DateTime(_anchor.year, _anchor.month + delta),
        _StatsPeriod.yearly => DateTime(_anchor.year + delta),
        _StatsPeriod.custom => _anchor,
      };
    });
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final range = _range;
    final lastDate = DateTime(now.year + 10, 12, 31);
    final firstDate = DateTime(2000);
    final initialStart =
        (_customRange?.start ?? range.start).isBefore(firstDate)
        ? firstDate
        : (_customRange?.start ?? range.start);
    final initialLastDay =
        _customRange?.end ??
        range.endExclusive.subtract(const Duration(days: 1));
    final initialEnd = initialLastDay.isAfter(lastDate)
        ? lastDate
        : initialLastDay;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: DateTimeRange(
        start: initialStart,
        end: initialEnd.isBefore(initialStart) ? initialStart : initialEnd,
      ),
      builder: (context, child) => Theme(
        data: FinanceTheme.dark,
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (!mounted || picked == null) return;

    setState(() {
      _period = _StatsPeriod.custom;
      _customRange = picked;
      _anchor = DateTime(
        picked.start.year,
        picked.start.month,
        picked.start.day,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final range = _range;
    final transactionsAsync = ref.watch(
      financeRangeTransactionsProvider(range),
    );
    final accountsAsync = ref.watch(financeVisibleAccountsProvider);
    final categoriesAsync = ref.watch(financeAllCategoriesProvider);

    final categories = categoriesAsync.valueOrNull ?? const <FinanceCategory>[];
    final categoriesById = <String, FinanceCategory>{
      for (final category in categories) category.id: category,
    };
    final visibleIds = accountsAsync.valueOrNull
        ?.map((account) => account.id)
        .toSet();
    final rawTransactions =
        transactionsAsync.valueOrNull ?? const <FinanceTransaction>[];
    final transactions = visibleIds == null
        ? rawTransactions
        : rawTransactions
              .where((transaction) => _touchesVisible(transaction, visibleIds))
              .toList(growable: false);
    final totals = FinancePeriodTotals.fromTransactions(transactions);
    final activeType = _mode == _StatsMode.income
        ? FinanceCategoryType.income
        : FinanceCategoryType.expense;
    final slices = _buildSlices(
      transactions: transactions,
      type: activeType,
      categoriesById: categoriesById,
    );
    final activeTotal = _mode == _StatsMode.income
        ? totals.income
        : totals.expense;

    return Column(
      key: const Key('stats_screen'),
      children: [
        _StatsPeriodHeader(
          label: _periodLabel,
          period: _period,
          onPrevious: () => _movePeriod(-1),
          onNext: () => _movePeriod(1),
          onPeriodSelected: _selectPeriod,
        ),
        _StatsModeTabs(
          income: totals.income,
          expense: totals.expense,
          selected: _mode,
          onSelected: (mode) {
            if (mode == _mode) return;
            setState(() => _mode = mode);
          },
        ),
        Expanded(
          child: _StatsContent(
            transactionsAsync: transactionsAsync,
            visibleIds: visibleIds,
            mode: _mode,
            total: activeTotal,
            slices: slices,
          ),
        ),
      ],
    );
  }
}

bool _touchesVisible(
  FinanceTransaction transaction,
  Set<String> visibleAccountIds,
) {
  if (visibleAccountIds.contains(transaction.accountId)) return true;
  final toAccountId = transaction.toAccountId;
  return toAccountId != null && visibleAccountIds.contains(toAccountId);
}

DateTime _periodStart(_StatsPeriod period, DateTime date) {
  return switch (period) {
    _StatsPeriod.weekly => DateTime(
      date.year,
      date.month,
      date.day - (date.weekday % 7),
    ),
    _StatsPeriod.monthly => DateTime(date.year, date.month),
    _StatsPeriod.yearly => DateTime(date.year),
    _StatsPeriod.custom => DateTime(date.year, date.month, date.day),
  };
}

String _shortDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final year = (date.year % 100).toString().padLeft(2, '0');
  return '$day/$month/$year';
}

// ── Cabecera y modos ────────────────────────────────────────

enum _StatsPeriod {
  weekly('Semanal'),
  monthly('Mensual'),
  yearly('Anual'),
  custom('Según un período');

  const _StatsPeriod(this.label);

  final String label;
}

enum _StatsMode {
  income('Ingresos'),
  expense('Gastos');

  const _StatsMode(this.label);

  final String label;
}

class _StatsPeriodHeader extends StatelessWidget {
  const _StatsPeriodHeader({
    required this.label,
    required this.period,
    required this.onPrevious,
    required this.onNext,
    required this.onPeriodSelected,
  });

  final String label;
  final _StatsPeriod period;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<_StatsPeriod> onPeriodSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
      child: Row(
        children: [
          IconButton(
            key: const Key('stats_period_previous'),
            onPressed: onPrevious,
            tooltip: 'Período anterior',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_left, size: 24),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                key: const Key('stats_period_label'),
                maxLines: 1,
                style: FinanceTextStyles.screenTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('stats_period_next'),
            onPressed: onNext,
            tooltip: 'Período siguiente',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_right, size: 24),
          ),
          PopupMenuButton<_StatsPeriod>(
            key: const Key('stats_period_menu'),
            tooltip: 'Cambiar período',
            onSelected: onPeriodSelected,
            itemBuilder: (_) => [
              for (final option in _StatsPeriod.values)
                PopupMenuItem(
                  key: ValueKey('stats_period_${option.name}'),
                  value: option,
                  child: Row(
                    children: [
                      Icon(
                        option == period
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 16,
                        color: option == period
                            ? FinanceColors.income
                            : FinanceColors.textMuted,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        option.label,
                        style: FinanceTextStyles.body.copyWith(
                          fontSize: 13,
                          color: option == period
                              ? FinanceColors.textPrimary
                              : FinanceColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(
                color: FinanceColors.cardSubtle,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: FinanceColors.divider, width: 0.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    period == _StatsPeriod.custom ? 'Período' : period.label,
                    style: FinanceTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: FinanceColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.expand_more,
                    size: 15,
                    color: FinanceColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsModeTabs extends StatelessWidget {
  const _StatsModeTabs({
    required this.income,
    required this.expense,
    required this.selected,
    required this.onSelected,
  });

  final double income;
  final double expense;
  final _StatsMode selected;
  final ValueChanged<_StatsMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: _StatsModeTab(
              mode: _StatsMode.income,
              amount: income,
              selected: selected == _StatsMode.income,
              onTap: () => onSelected(_StatsMode.income),
            ),
          ),
          Container(width: 0.5, height: 44, color: FinanceColors.divider),
          Expanded(
            child: _StatsModeTab(
              mode: _StatsMode.expense,
              amount: expense,
              selected: selected == _StatsMode.expense,
              onTap: () => onSelected(_StatsMode.expense),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsModeTab extends StatelessWidget {
  const _StatsModeTab({
    required this.mode,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final _StatsMode mode;
  final double amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = mode == _StatsMode.income
        ? FinanceColors.income
        : FinanceColors.expense;

    return Semantics(
      button: true,
      selected: selected,
      label: '${mode.label} ${FinanceFormatters.formatMoney(amount)}',
      child: InkWell(
        key: ValueKey('stats_mode_${mode.name}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 7),
          color: selected ? color.withValues(alpha: 0.09) : Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                mode.label,
                style: FinanceTextStyles.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? color : FinanceColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  FinanceFormatters.formatMoney(amount),
                  maxLines: 1,
                  style: FinanceTextStyles.amount.copyWith(
                    fontSize: 14,
                    color: selected
                        ? FinanceColors.textPrimary
                        : FinanceColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: selected ? 42 : 0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: selected ? color : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Contenido ───────────────────────────────────────────────

class _StatsContent extends StatelessWidget {
  const _StatsContent({
    required this.transactionsAsync,
    required this.visibleIds,
    required this.mode,
    required this.total,
    required this.slices,
  });

  final AsyncValue<List<FinanceTransaction>> transactionsAsync;
  final Set<String>? visibleIds;
  final _StatsMode mode;
  final double total;
  final List<_CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    final raw = transactionsAsync.valueOrNull ?? const <FinanceTransaction>[];
    final hasVisibleTransactions = visibleIds == null
        ? raw.isNotEmpty
        : raw.any((transaction) => _touchesVisible(transaction, visibleIds!));

    if (transactionsAsync.isLoading && raw.isEmpty) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (transactionsAsync.hasError && raw.isEmpty) {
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

    if (!hasVisibleTransactions || total == 0) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          FinanceEmptyState(
            key: const Key('stats_empty'),
            icon: Icons.pie_chart_outline,
            title: mode == _StatsMode.income
                ? 'Sin ingresos en este período'
                : 'Sin gastos en este período',
            message:
                'Cuando registres movimientos, verás acá su distribución '
                'por categoría.',
          ),
        ],
      );
    }

    return ListView(
      key: const Key('stats_list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        _PieCard(mode: mode, slices: slices),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              'Categorías',
              style: FinanceTextStyles.sectionTitle.copyWith(fontSize: 15),
            ),
            const Spacer(),
            Text(
              '${slices.length} ${slices.length == 1 ? 'categoría' : 'categorías'}',
              style: FinanceTextStyles.muted,
            ),
          ],
        ),
        const SizedBox(height: 8),
        _CategoryList(slices: slices),
        const SizedBox(height: 9),
        Text(
          'Ordenado de mayor a menor participación.',
          style: FinanceTextStyles.muted.copyWith(
            color: FinanceColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PieCard extends StatelessWidget {
  const _PieCard({required this.mode, required this.slices});

  final _StatsMode mode;
  final List<_CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('stats_pie_card'),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'Distribución de ${mode.label.toLowerCase()}',
              style: FinanceTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: FinanceColors.textSecondary,
              ),
            ),
          ),
          SizedBox(height: 300, child: _CategoryPieChart(slices: slices)),
        ],
      ),
    );
  }
}

class _CategoryPieChart extends StatelessWidget {
  const _CategoryPieChart({required this.slices});

  final List<_CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final radius = width < 340 ? 48.0 : 58.0;
        final center = Offset(width / 2, height / 2);
        final labelWidth = math.max(
          62.0,
          math.min(94.0, (width - 2 * (radius + 24)) / 2),
        );

        var cursor = -math.pi / 2;
        final callouts = <_Callout>[];
        for (var index = 0; index < slices.length; index++) {
          final slice = slices[index];
          final sweep = math.pi * 2 * (slice.amount / _totalAmount);
          final mid = cursor + sweep / 2;
          final right = math.cos(mid) >= 0;
          final desiredY = (center.dy + math.sin(mid) * (height * 0.31))
              .clamp(18.0, height - 18.0)
              .toDouble();
          callouts.add(
            _Callout(
              index: index,
              midAngle: mid,
              right: right,
              desiredY: desiredY,
            ),
          );
          cursor += sweep;
        }

        _layoutCallouts(callouts, height);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: center.dx - radius - 10,
              top: center.dy - radius - 10,
              width: radius * 2 + 20,
              height: radius * 2 + 20,
              child: PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  centerSpaceRadius: radius * 0.52,
                  sectionsSpace: 2,
                  pieTouchData: PieTouchData(enabled: false),
                  sections: [
                    for (var index = 0; index < slices.length; index++)
                      PieChartSectionData(
                        value: slices[index].amount,
                        color: slices[index].color,
                        radius: radius,
                        showTitle: false,
                      ),
                  ],
                ),
                key: const Key('stats_pie_chart'),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _CalloutPainter(
                    center: center,
                    radius: radius,
                    labelWidth: labelWidth,
                    callouts: callouts,
                  ),
                ),
              ),
            ),
            for (final callout in callouts)
              Positioned(
                left: callout.right
                    ? center.dx + radius + 22
                    : center.dx - radius - 22 - labelWidth,
                top: callout.y - 15,
                width: labelWidth,
                height: 30,
                child: Align(
                  alignment: callout.right
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: Text(
                    '${slices[callout.index].name} '
                    '${slices[callout.index].percentage.toStringAsFixed(1)}%',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: callout.right ? TextAlign.left : TextAlign.right,
                    style: const TextStyle(
                      fontSize: 9.5,
                      height: 1.12,
                      fontWeight: FontWeight.w500,
                      color: FinanceColors.textPrimary,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  double get _totalAmount =>
      slices.fold<double>(0, (sum, slice) => sum + slice.amount);
}

void _layoutCallouts(List<_Callout> callouts, double height) {
  const gap = 38.0;
  const minY = 18.0;
  final maxY = height - 18;

  for (final right in [false, true]) {
    final side = callouts.where((callout) => callout.right == right).toList()
      ..sort((a, b) => a.desiredY.compareTo(b.desiredY));
    if (side.isEmpty) continue;

    if ((side.length - 1) * gap > maxY - minY) {
      final step = (maxY - minY) / math.max(1, side.length - 1);
      for (var index = 0; index < side.length; index++) {
        side[index].y = minY + step * index;
      }
      continue;
    }

    var cursor = minY;
    for (final callout in side) {
      callout.y = math.max(callout.desiredY, cursor);
      cursor = callout.y + gap;
    }
    final overflow = (side.last.y - maxY).clamp(0.0, double.infinity);
    if (overflow > 0) {
      for (final callout in side) {
        callout.y -= overflow;
      }
    }
  }
}

class _Callout {
  _Callout({
    required this.index,
    required this.midAngle,
    required this.right,
    required this.desiredY,
  }) : y = desiredY;

  final int index;
  final double midAngle;
  final bool right;
  final double desiredY;
  double y;
}

class _CalloutPainter extends CustomPainter {
  const _CalloutPainter({
    required this.center,
    required this.radius,
    required this.labelWidth,
    required this.callouts,
  });

  final Offset center;
  final double radius;
  final double labelWidth;
  final List<_Callout> callouts;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = FinanceColors.textMuted.withValues(alpha: 0.75)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()
      ..color = FinanceColors.textSecondary.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;

    for (final callout in callouts) {
      final start =
          center +
          Offset(
            math.cos(callout.midAngle) * (radius + 1),
            math.sin(callout.midAngle) * (radius + 1),
          );
      final elbow = Offset(
        callout.right ? center.dx + radius + 13 : center.dx - radius - 13,
        callout.y,
      );
      final end = Offset(
        callout.right ? center.dx + radius + 20 : center.dx - radius - 20,
        callout.y,
      );
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..lineTo(elbow.dx, elbow.dy)
        ..lineTo(end.dx, end.dy);
      canvas.drawPath(path, linePaint);
      canvas.drawCircle(start, 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CalloutPainter oldDelegate) =>
      oldDelegate.center != center ||
      oldDelegate.radius != radius ||
      oldDelegate.labelWidth != labelWidth ||
      oldDelegate.callouts != callouts;
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.slices});

  final List<_CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('stats_category_list'),
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < slices.length; index++) ...[
            _CategoryRow(slice: slices[index]),
            if (index < slices.length - 1)
              const Divider(
                height: 1,
                thickness: 0.5,
                indent: 14,
                endIndent: 14,
                color: FinanceColors.divider,
              ),
          ],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.slice});

  final _CategorySlice slice;

  @override
  Widget build(BuildContext context) {
    final percentage = math.max(1, slice.percentage.round());
    final badgeTextColor = slice.color.computeLuminance() > 0.55
        ? FinanceColors.background
        : Colors.white;

    return Padding(
      key: ValueKey('stats_category_${slice.id}'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: slice.color,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$percentage%',
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: badgeTextColor,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: slice.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              slice.icon,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              slice.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FinanceTextStyles.body.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 112),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                FinanceFormatters.formatMoney(slice.amount),
                maxLines: 1,
                style: FinanceTextStyles.amount.copyWith(fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Agregación de categorías ────────────────────────────────

class _CategorySlice {
  const _CategorySlice({
    required this.id,
    required this.name,
    required this.icon,
    required this.amount,
    required this.color,
    required this.percentage,
  });

  final String id;
  final String name;
  final String icon;
  final double amount;
  final Color color;
  final double percentage;
}

class _RawCategoryAmount {
  const _RawCategoryAmount({
    required this.id,
    required this.name,
    required this.icon,
    required this.amount,
  });

  final String id;
  final String name;
  final String icon;
  final double amount;
}

const List<Color> _statsPalette = [
  FinanceColors.chartCoral,
  FinanceColors.chartOrange,
  FinanceColors.chartYellow,
  FinanceColors.chartBrightYellow,
  FinanceColors.chartLime,
  FinanceColors.chartTeal,
  FinanceColors.chartPurple,
  FinanceColors.chartCyan,
];

List<_CategorySlice> _buildSlices({
  required List<FinanceTransaction> transactions,
  required FinanceCategoryType type,
  required Map<String, FinanceCategory> categoriesById,
}) {
  final amounts = <String, double>{};
  for (final transaction in transactions) {
    final matches = type == FinanceCategoryType.income
        ? transaction.isIncome
        : transaction.isExpense;
    if (!matches) continue;
    final key = transaction.categoryId ?? '__none__';
    amounts[key] = (amounts[key] ?? 0) + transaction.amount;
  }
  if (amounts.isEmpty) return const [];

  final raw = <_RawCategoryAmount>[];
  for (final entry in amounts.entries) {
    final category = categoriesById[entry.key];
    raw.add(
      _RawCategoryAmount(
        id: entry.key,
        name: category?.name ?? 'Sin categoría',
        icon: category?.icon ?? '•',
        amount: entry.value,
      ),
    );
  }
  raw.sort((a, b) => b.amount.compareTo(a.amount));

  final grouped = <_RawCategoryAmount>[];
  if (raw.length <= 6) {
    grouped.addAll(raw);
  } else {
    grouped.addAll(raw.take(5));
    final otherAmount = raw
        .skip(5)
        .fold<double>(0, (sum, item) => sum + item.amount);
    grouped.add(
      _RawCategoryAmount(
        id: '__other__',
        name: 'Otros',
        icon: '…',
        amount: otherAmount,
      ),
    );
  }

  final total = grouped.fold<double>(0, (sum, item) => sum + item.amount);
  if (total <= 0) return const [];

  return List.unmodifiable([
    for (var index = 0; index < grouped.length; index++)
      _CategorySlice(
        id: grouped[index].id,
        name: grouped[index].name,
        icon: grouped[index].icon,
        amount: grouped[index].amount,
        color: _statsPalette[index % _statsPalette.length],
        percentage: grouped[index].amount / total * 100,
      ),
  ]);
}
