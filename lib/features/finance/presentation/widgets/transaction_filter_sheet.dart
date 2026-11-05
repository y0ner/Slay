import 'package:flutter/material.dart';

import '../../domain/finance_account.dart';
import '../../domain/finance_category.dart';
import '../../domain/finance_transaction.dart';
import '../../theme/finance_theme.dart';

/// Filtros aplicables a la lista de movimientos.
///
/// El rango de fechas es inclusivo por día: `to` incluye todos los
/// movimientos de esa fecha. Las transferencias coinciden con una cuenta
/// tanto si es la origen como si es la destino.
@immutable
class FinanceTransactionFilters {
  const FinanceTransactionFilters({
    this.accountId,
    this.categoryId,
    this.from,
    this.to,
  });

  static const empty = FinanceTransactionFilters();

  final String? accountId;
  final String? categoryId;
  final DateTime? from;
  final DateTime? to;

  bool get hasDateRange => from != null || to != null;

  int get activeCount =>
      (accountId == null ? 0 : 1) +
      (categoryId == null ? 0 : 1) +
      (hasDateRange ? 1 : 0);

  bool get isActive => activeCount > 0;

  DateTimeRange? get dateRange {
    final start = from;
    final end = to;
    if (start == null || end == null) return null;
    return DateTimeRange(start: start, end: end);
  }

  bool matches(FinanceTransaction transaction) {
    final account = accountId;
    if (account != null &&
        transaction.accountId != account &&
        transaction.toAccountId != account) {
      return false;
    }

    final category = categoryId;
    if (category != null && transaction.categoryId != category) {
      return false;
    }

    final start = from;
    if (start != null) {
      final dayStart = DateTime(start.year, start.month, start.day);
      if (transaction.date.isBefore(dayStart)) return false;
    }

    final end = to;
    if (end != null) {
      final dayEnd = DateTime(
        end.year,
        end.month,
        end.day,
      ).add(const Duration(days: 1));
      if (!transaction.date.isBefore(dayEnd)) return false;
    }

    return true;
  }
}

/// Abre el diálogo de filtros. Devuelve `null` si el usuario cancela.
Future<FinanceTransactionFilters?> showFinanceTransactionFilterSheet(
  BuildContext context, {
  required FinanceTransactionFilters filters,
  required List<FinanceAccount> accounts,
  required List<FinanceCategory> categories,
}) {
  return showModalBottomSheet<FinanceTransactionFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: FinanceColors.card,
    builder: (_) => _TransactionFilterSheet(
      filters: filters,
      accounts: accounts,
      categories: categories,
    ),
  );
}

class _TransactionFilterSheet extends StatefulWidget {
  const _TransactionFilterSheet({
    required this.filters,
    required this.accounts,
    required this.categories,
  });

  final FinanceTransactionFilters filters;
  final List<FinanceAccount> accounts;
  final List<FinanceCategory> categories;

  @override
  State<_TransactionFilterSheet> createState() =>
      _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends State<_TransactionFilterSheet> {
  static const _all = '__all__';

  late String _accountId;
  late String _categoryId;
  DateTimeRange? _range;
  String? _error;

  @override
  void initState() {
    super.initState();
    final accountId = widget.filters.accountId;
    final categoryId = widget.filters.categoryId;
    // Un filtro puede apuntar a una cuenta/categoría que ya se ocultó o
    // eliminó. El Dropdown no admite un `value` fuera de sus items.
    _accountId =
        accountId != null && widget.accounts.any((a) => a.id == accountId)
        ? accountId
        : _all;
    _categoryId =
        categoryId != null && widget.categories.any((c) => c.id == categoryId)
        ? categoryId
        : _all;
    _range = widget.filters.dateRange;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return ConstrainedBox(
      key: const Key('finance_filter_sheet'),
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: FinanceColors.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filtrar movimientos',
                      style: FinanceTextStyles.sectionTitle,
                    ),
                  ),
                  TextButton(
                    key: const Key('finance_filter_clear'),
                    onPressed: _clear,
                    child: const Text('Limpiar'),
                  ),
                  IconButton(
                    key: const Key('finance_filter_close'),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FilterLabel('Cuenta'),
                    const SizedBox(height: 6),
                    _AccountField(
                      accounts: widget.accounts,
                      value: _accountId,
                      allValue: _all,
                      onChanged: (value) =>
                          setState(() => _accountId = value ?? _all),
                    ),
                    const SizedBox(height: 16),
                    const _FilterLabel('Categoría'),
                    const SizedBox(height: 6),
                    _CategoryField(
                      categories: widget.categories,
                      value: _categoryId,
                      allValue: _all,
                      onChanged: (value) =>
                          setState(() => _categoryId = value ?? _all),
                    ),
                    const SizedBox(height: 16),
                    const _FilterLabel('Rango de fechas'),
                    const SizedBox(height: 6),
                    _DateRangeField(
                      range: _range,
                      onTap: _pickRange,
                      onClear: _range == null
                          ? null
                          : () => setState(() => _range = null),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: FinanceTextStyles.caption.copyWith(
                          color: FinanceColors.expense,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('finance_filter_apply'),
                  onPressed: _apply,
                  child: const Text('Aplicar filtros'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Rango de fechas',
      saveText: 'Aplicar',
      cancelText: 'Cancelar',
      builder: (context, child) => Theme(
        data: FinanceTheme.dark,
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _range = DateTimeRange(
        start: DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        ),
        end: DateTime(picked.end.year, picked.end.month, picked.end.day),
      );
      _error = null;
    });
  }

  void _clear() {
    setState(() {
      _accountId = _all;
      _categoryId = _all;
      _range = null;
      _error = null;
    });
  }

  void _apply() {
    final from = _range?.start;
    final to = _range?.end;
    if (from != null && to != null && from.isAfter(to)) {
      setState(
        () => _error = 'La fecha inicial no puede ser posterior a la final.',
      );
      return;
    }
    Navigator.of(context).pop(
      FinanceTransactionFilters(
        accountId: _accountId == _all ? null : _accountId,
        categoryId: _categoryId == _all ? null : _categoryId,
        from: from,
        to: to,
      ),
    );
  }
}

class _FilterLabel extends StatelessWidget {
  const _FilterLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: FinanceTextStyles.muted.copyWith(
        letterSpacing: 0.8,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _AccountField extends StatelessWidget {
  const _AccountField({
    required this.accounts,
    required this.value,
    required this.allValue,
    required this.onChanged,
  });

  final List<FinanceAccount> accounts;
  final String value;
  final String allValue;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: const Key('finance_filter_account'),
      value: value,
      isExpanded: true,
      dropdownColor: FinanceColors.card,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.account_balance_wallet_outlined, size: 18),
      ),
      items: [
        DropdownMenuItem(
          value: allValue,
          child: const Text('Todas las cuentas'),
        ),
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Text(
              account.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.categories,
    required this.value,
    required this.allValue,
    required this.onChanged,
  });

  final List<FinanceCategory> categories;
  final String value;
  final String allValue;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: const Key('finance_filter_category'),
      value: value,
      isExpanded: true,
      dropdownColor: FinanceColors.card,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.sell_outlined, size: 18),
      ),
      items: [
        DropdownMenuItem(
          value: allValue,
          child: const Text('Todas las categorías'),
        ),
        for (final category in categories)
          DropdownMenuItem(
            value: category.id,
            child: Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _DateRangeField extends StatelessWidget {
  const _DateRangeField({
    required this.range,
    required this.onTap,
    required this.onClear,
  });

  final DateTimeRange? range;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final label = range == null
        ? 'Cualquier fecha'
        : '${_dateLabel(range!.start)}  →  ${_dateLabel(range!.end)}';

    return Material(
      color: FinanceColors.cardSubtle,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: const Key('finance_filter_date_range'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: FinanceColors.divider),
          ),
          child: Row(
            children: [
              const Icon(Icons.date_range, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: range == null
                      ? FinanceTextStyles.caption
                      : FinanceTextStyles.body,
                ),
              ),
              if (onClear != null)
                IconButton(
                  key: const Key('finance_filter_date_clear'),
                  onPressed: onClear,
                  tooltip: 'Quitar rango',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 16),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.chevron_right, size: 18),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _dateLabel(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}
