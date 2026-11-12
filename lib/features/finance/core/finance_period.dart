import '../domain/finance_transaction.dart';
import '../domain/money.dart';

/// Nombres cortos usados por las vistas de transacciones.
///
/// Se declaran a mano en español para que las tres vistas compartan la
/// misma etiqueta sin depender de la localización global de Slay.
const List<String> financeMonthShortNames = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sept',
  'oct',
  'nov',
  'dic',
];

/// Índice 0 = domingo, igual que la matriz del calendario.
const List<String> financeWeekdayHeaders = [
  'dom',
  'lun',
  'mar',
  'mié',
  'jue',
  'vie',
  'sáb',
];

/// Etiqueta corta del día de la semana (`lun`, `mar`, ...).
String financeWeekdayLabel(DateTime date) {
  const weekdays = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
  return weekdays[date.weekday - 1];
}

String financeMonthYearLabel(DateTime date) {
  return '${financeMonthShortNames[date.month - 1]} ${date.year}';
}

String financeDayMonthLabel(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  return '$month.${date.year}';
}

String financeLongDateLabel(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  return '${financeWeekdayLabel(date)} $day '
      '${financeMonthShortNames[date.month - 1]} ${date.year}';
}

String financeWeekRangeLabel(DateTime start, DateTime endInclusive) {
  final startDay = start.day.toString().padLeft(2, '0');
  final startMonth = start.month.toString().padLeft(2, '0');
  final endDay = endInclusive.day.toString().padLeft(2, '0');
  final endMonth = endInclusive.month.toString().padLeft(2, '0');
  return '$startDay.$startMonth ~ $endDay.$endMonth';
}

/// Totales de un período.
///
/// Las transferencias no suman como ingreso ni como gasto: solo mueven
/// dinero entre cuentas. La comisión de una transferencia tampoco entra
/// en estos totales; su efecto queda en el saldo de la cuenta origen.
class FinancePeriodTotals {
  const FinancePeriodTotals({required this.income, required this.expense});

  factory FinancePeriodTotals.fromTransactions(
    Iterable<FinanceTransaction> transactions,
  ) {
    var income = 0.0;
    var expense = 0.0;
    for (final transaction in transactions) {
      switch (transaction.type) {
        case FinanceTransactionType.income:
          income += transaction.amount;
        case FinanceTransactionType.expense:
          expense += transaction.amount;
        case FinanceTransactionType.transfer:
          break;
      }
    }
    return FinancePeriodTotals(
      income: roundMoney(income),
      expense: roundMoney(expense),
    );
  }

  final double income;
  final double expense;

  double get balance => roundMoney(income - expense);
}

/// Grupo de movimientos de un mismo día.
class FinanceDayGroup {
  FinanceDayGroup({
    required this.day,
    required List<FinanceTransaction> transactions,
  }) : transactions = List.unmodifiable(transactions),
       totals = FinancePeriodTotals.fromTransactions(transactions);

  final DateTime day;
  final List<FinanceTransaction> transactions;
  final FinancePeriodTotals totals;
}

/// Agrupa por fecha descendente y conserva los movimientos más recientes
/// primero dentro de cada día.
List<FinanceDayGroup> financeGroupByDay(
  Iterable<FinanceTransaction> transactions,
) {
  final buckets = <DateTime, List<FinanceTransaction>>{};
  for (final transaction in transactions) {
    final day = DateTime(
      transaction.date.year,
      transaction.date.month,
      transaction.date.day,
    );
    buckets.putIfAbsent(day, () => <FinanceTransaction>[]).add(transaction);
  }

  final days = buckets.keys.toList()..sort((a, b) => b.compareTo(a));
  return List.unmodifiable([
    for (final day in days)
      FinanceDayGroup(
        day: day,
        transactions: buckets[day]!..sort(_newestFirst),
      ),
  ]);
}

/// Semana domingo-sábado de un mes, con los movimientos del mes que caen
/// dentro de sus límites. Las semanas se devuelven de la más reciente a
/// la más antigua, como en el acordeón mensual.
class FinanceWeekGroup {
  FinanceWeekGroup({
    required this.start,
    required this.endInclusive,
    required List<FinanceTransaction> transactions,
  }) : transactions = List.unmodifiable(transactions),
       totals = FinancePeriodTotals.fromTransactions(transactions);

  final DateTime start;
  final DateTime endInclusive;
  final List<FinanceTransaction> transactions;
  final FinancePeriodTotals totals;

  String get rangeLabel => financeWeekRangeLabel(start, endInclusive);
}

List<FinanceWeekGroup> financeWeeksOfMonth({
  required int year,
  required int month,
  required Iterable<FinanceTransaction> transactions,
}) {
  final monthStart = DateTime(year, month);
  final nextMonth = DateTime(year, month + 1);
  final monthTransactions = transactions
      .where(
        (transaction) =>
            !transaction.date.isBefore(monthStart) &&
            transaction.date.isBefore(nextMonth),
      )
      .toList(growable: false);

  final weeks = <FinanceWeekGroup>[];
  var cursor = monthStart.subtract(Duration(days: monthStart.weekday % 7));

  while (cursor.isBefore(nextMonth)) {
    final endExclusive = cursor.add(const Duration(days: 7));
    final weekTransactions =
        monthTransactions
            .where(
              (transaction) =>
                  !transaction.date.isBefore(cursor) &&
                  transaction.date.isBefore(endExclusive),
            )
            .toList()
          ..sort(_newestFirst);

    weeks.add(
      FinanceWeekGroup(
        start: cursor,
        endInclusive: endExclusive.subtract(const Duration(days: 1)),
        transactions: weekTransactions,
      ),
    );
    cursor = endExclusive;
  }

  return List.unmodifiable(weeks.reversed);
}

/// Resumen de un mes dentro de la vista anual.
class FinanceMonthSummary {
  FinanceMonthSummary({
    required this.month,
    required List<FinanceTransaction> transactions,
    required this.weeks,
  }) : transactions = List.unmodifiable(transactions),
       totals = FinancePeriodTotals.fromTransactions(transactions);

  final int month;
  final List<FinanceTransaction> transactions;
  final List<FinanceWeekGroup> weeks;
  final FinancePeriodTotals totals;
}

/// Los 12 meses del año, de diciembre a enero.
List<FinanceMonthSummary> financeMonthsOfYear({
  required int year,
  required Iterable<FinanceTransaction> transactions,
}) {
  final yearStart = DateTime(year);
  final nextYear = DateTime(year + 1);
  final byMonth = List.generate(13, (_) => <FinanceTransaction>[]);

  for (final transaction in transactions) {
    final date = transaction.date;
    if (date.isBefore(yearStart) || !date.isBefore(nextYear)) continue;
    byMonth[date.month].add(transaction);
  }

  return List.unmodifiable([
    for (var month = 12; month >= 1; month--)
      FinanceMonthSummary(
        month: month,
        transactions: byMonth[month]..sort(_newestFirst),
        weeks: financeWeeksOfMonth(
          year: year,
          month: month,
          transactions: byMonth[month],
        ),
      ),
  ]);
}

/// Celdas de la matriz mensual, con domingo como primera columna.
///
/// Los huecos anteriores y posteriores se representan con `null`; la
/// longitud siempre es múltiplo de 7.
List<DateTime?> financeCalendarCells({required int year, required int month}) {
  final first = DateTime(year, month);
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final leading = first.weekday % 7;
  final cells = <DateTime?>[
    for (var i = 0; i < leading; i++) null,
    for (var day = 1; day <= daysInMonth; day++) DateTime(year, month, day),
  ];
  final trailing = (7 - cells.length % 7) % 7;
  for (var i = 0; i < trailing; i++) {
    cells.add(null);
  }
  return List.unmodifiable(cells);
}

int _newestFirst(FinanceTransaction a, FinanceTransaction b) {
  final byDate = b.date.compareTo(a.date);
  if (byDate != 0) return byDate;
  return b.updatedAt.compareTo(a.updatedAt);
}
