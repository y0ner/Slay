import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/finance_formatters.dart';
import '../../core/finance_period.dart';
import '../../data/repositories/finance_transaction_repository.dart';
import '../../domain/finance_account.dart';
import '../../domain/finance_category.dart';
import '../../domain/finance_transaction.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';
import '../widgets/finance_empty_state.dart';
import '../widgets/finance_metrics_banner.dart';
import '../widgets/transaction_filter_sheet.dart';

/// Pantalla de Transacciones con sus tres sub-pestañas.
///
/// Diario y Calendario comparten el mes seleccionado en la cabecera.
/// Mensual cambia esa cabecera por el año y muestra un acordeón de meses
/// con el desglose semanal. Las tres vistas consumen los mismos streams
/// de Drift, así que un movimiento guardado desde el formulario aparece
/// aquí sin refrescar manualmente.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key, this.initialMonth});

  /// Permite abrir la pantalla en un mes concreto (tests o navegación
  /// futura desde un resumen). En producción arranca en el mes actual.
  final DateTime? initialMonth;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  late DateTime _anchor;
  _TransactionsViewTab _tab = _TransactionsViewTab.daily;
  bool _searchOpen = false;
  String _searchQuery = '';
  FinanceTransactionFilters _filters = FinanceTransactionFilters.empty;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMonth ?? DateTime.now();
    _anchor = DateTime(initial.year, initial.month);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isMonthly => _tab == _TransactionsViewTab.monthly;
  bool get _isFiltering => _searchQuery.trim().isNotEmpty || _filters.isActive;

  void _selectTab(_TransactionsViewTab tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
  }

  void _movePeriod(int delta) {
    setState(() {
      _anchor = _isMonthly
          ? DateTime(_anchor.year + delta, _anchor.month)
          : DateTime(_anchor.year, _anchor.month + delta);
    });
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
  }

  void _clearAllFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _filters = FinanceTransactionFilters.empty;
      _searchOpen = false;
    });
  }

  Future<void> _openFilters() async {
    final accounts =
        ref.read(financeVisibleAccountsProvider).valueOrNull ??
        const <FinanceAccount>[];
    final categories =
        ref.read(financeAllCategoriesProvider).valueOrNull ??
        const <FinanceCategory>[];

    final result = await showFinanceTransactionFilterSheet(
      context,
      filters: _filters,
      accounts: accounts,
      categories: categories,
    );
    if (!mounted || result == null) return;
    setState(() => _filters = result);
  }

  final Set<String> _selectedIds = <String>{};
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  void _openEdit(FinanceTransaction transaction) {
    context.push(
      '/finance/transactions/${transaction.id}/edit',
      extra: transaction,
    );
  }

  void _toggleSelection(FinanceTransaction transaction) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedIds.contains(transaction.id)) {
        _selectedIds.remove(transaction.id);
      } else {
        _selectedIds.add(transaction.id);
      }
    });
  }

  void _enterSelectionMode(FinanceTransaction transaction) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIds.add(transaction.id);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectedIds.clear();
    });
  }

  void _toggleSelectAll(List<FinanceTransaction> transactions) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedIds.length == transactions.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(transactions.map((t) => t.id));
      }
    });
  }

  double _calculateSelectedTotal(List<FinanceTransaction> transactions) {
    return transactions
        .where((t) => _selectedIds.contains(t.id))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  Future<void> _confirmDeleteSelected() async {
    final count = _selectedIds.length;
    if (count == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: FinanceColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: FinanceColors.cardBorder, width: 1),
        ),
        title: const Text(
          'Eliminar movimientos',
          style: FinanceTextStyles.sectionTitle,
        ),
        content: Text(
          '¿Deseas eliminar los $count movimientos seleccionados? Esta acción recalculará los saldos de tus cuentas.',
          style: FinanceTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: FinanceColors.expense,
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final toDelete = List<String>.from(_selectedIds);
    final repo = ref.read(financeTransactionRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    for (final id in toDelete) {
      await repo.deleteTransaction(id);
    }

    if (!mounted) return;
    setState(() {
      _selectedIds.clear();
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          count == 1
              ? '1 movimiento eliminado'
              : '$count movimientos eliminados',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtering = _isFiltering;
    final AsyncValue<List<FinanceTransaction>> activeTransactions;
    if (filtering) {
      activeTransactions = ref.watch(financeAllTransactionsProvider);
    } else if (_isMonthly) {
      activeTransactions = ref.watch(
        financeYearTransactionsProvider(_anchor.year),
      );
    } else {
      activeTransactions = ref.watch(
        financeMonthlyTransactionsProvider(_anchor),
      );
    }

    final accounts =
        ref.watch(financeVisibleAccountsProvider).valueOrNull ??
        const <FinanceAccount>[];
    final categories =
        ref.watch(financeAllCategoriesProvider).valueOrNull ??
        const <FinanceCategory>[];
    final accountsById = <String, FinanceAccount>{
      for (final account in accounts) account.id: account,
    };
    final categoriesById = <String, FinanceCategory>{
      for (final category in categories) category.id: category,
    };

    final source =
        activeTransactions.valueOrNull ?? const <FinanceTransaction>[];
    final transactions = filtering
        ? _applySearchAndFilters(
            source,
            accountsById: accountsById,
            categoriesById: categoriesById,
          )
        : source;
    final totals = FinancePeriodTotals.fromTransactions(transactions);

    final selectedTransactions = transactions
        .where((t) => _selectedIds.contains(t.id))
        .toList();
    final displayTotals = _isSelectionMode
        ? FinancePeriodTotals.fromTransactions(selectedTransactions)
        : totals;

    return Column(
      key: const Key('transactions_screen'),
      children: [
        if (_isSelectionMode)
          _SelectionHeader(
            selectedCount: _selectedIds.length,
            onClose: _exitSelectionMode,
            onDelete: _confirmDeleteSelected,
            onToggleSelectAll: () => _toggleSelectAll(transactions),
            isAllSelected:
                transactions.isNotEmpty &&
                _selectedIds.length == transactions.length,
          )
        else
          _PeriodHeader(
            label: filtering
                ? (_searchQuery.trim().isEmpty
                      ? 'Resultados filtrados'
                      : 'Resultados de búsqueda')
                : (_isMonthly
                      ? '${_anchor.year}'
                      : financeMonthYearLabel(_anchor)),
            onPrevious: () => _movePeriod(-1),
            onNext: () => _movePeriod(1),
            isYear: _isMonthly,
            filtering: filtering,
            filterCount: _filters.activeCount,
            searchOpen: _searchOpen,
            onSearch: _toggleSearch,
            onFilter: _openFilters,
            onEditMode: transactions.isEmpty
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedIds.add(transactions.first.id);
                    });
                  },
          ),
        if (_isSelectionMode)
          _SelectionSummaryBar(
            selectedCount: _selectedIds.length,
            totalAmount: _calculateSelectedTotal(transactions),
          ),
        if (!_isSelectionMode && _searchOpen)
          _SearchField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onClose: _toggleSearch,
          ),
        if (!_isSelectionMode && filtering)
          _FilterResultsBar(
            count: transactions.length,
            activeFilterCount: _filters.activeCount,
            onClear: _clearAllFilters,
          )
        else if (!_isSelectionMode)
          _TransactionsTabBar(selected: _tab, onSelected: _selectTab),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: FinanceMetricsBanner(
            key: const Key('finance_period_summary'),
            metrics: [
              FinanceMetric(
                label: 'Ingresos',
                value: displayTotals.income,
                color: FinanceColors.income,
              ),
              FinanceMetric(
                label: 'Gastos',
                value: displayTotals.expense,
                color: FinanceColors.expense,
              ),
              FinanceMetric(
                label: 'Balance',
                value: displayTotals.balance,
                color: displayTotals.balance < 0
                    ? FinanceColors.expense
                    : FinanceColors.balanceNeutral,
              ),
            ],
          ),
        ),
        Expanded(
          child: filtering
              ? _buildFilteredContent(
                  activeTransactions: activeTransactions,
                  transactions: transactions,
                  accountsById: accountsById,
                  categoriesById: categoriesById,
                )
              : _buildContent(
                  activeTransactions: activeTransactions,
                  transactions: transactions,
                  accountsById: accountsById,
                  categoriesById: categoriesById,
                ),
        ),
      ],
    );
  }

  List<FinanceTransaction> _applySearchAndFilters(
    List<FinanceTransaction> source, {
    required Map<String, FinanceAccount> accountsById,
    required Map<String, FinanceCategory> categoriesById,
  }) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = <FinanceTransaction>[];

    for (final transaction in source) {
      if (!_filters.matches(transaction)) continue;
      if (query.isNotEmpty) {
        final category = categoriesById[transaction.categoryId]?.name;
        final account = accountsById[transaction.accountId]?.name;
        final toAccount = accountsById[transaction.toAccountId]?.name;
        final typeLabel = switch (transaction.type) {
          FinanceTransactionType.income => 'ingreso',
          FinanceTransactionType.expense => 'gasto',
          FinanceTransactionType.transfer => 'transferencia',
        };
        final haystack = [
          transaction.note,
          transaction.description,
          transaction.tag,
          category,
          account,
          toAccount,
          typeLabel,
        ].whereType<String>().map((value) => value.toLowerCase()).join(' ');
        if (!haystack.contains(query)) continue;
      }
      filtered.add(transaction);
    }

    return List.unmodifiable(filtered);
  }

  Widget _buildFilteredContent({
    required AsyncValue<List<FinanceTransaction>> activeTransactions,
    required List<FinanceTransaction> transactions,
    required Map<String, FinanceAccount> accountsById,
    required Map<String, FinanceCategory> categoriesById,
  }) {
    if (activeTransactions.hasError && transactions.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: const [
          FinanceEmptyState(
            icon: Icons.error_outline,
            title: 'No se pudieron cargar los movimientos',
            message: 'Intenta de nuevo en un momento.',
          ),
        ],
      );
    }

    if (activeTransactions.isLoading && transactions.isEmpty) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (transactions.isEmpty) {
      return ListView(
        key: const Key('finance_filtered_results'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: const [
          FinanceEmptyState(
            icon: Icons.search_off,
            title: 'Sin resultados',
            message:
                'No hay movimientos que coincidan con la búsqueda y los '
                'filtros seleccionados.',
          ),
        ],
      );
    }

    final groups = financeGroupByDay(transactions);
    return ListView(
      key: const Key('finance_filtered_results'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        for (final group in groups)
          _DaySection(
            group: group,
            accountsById: accountsById,
            categoriesById: categoriesById,
            selectedIds: _selectedIds,
            isSelectionMode: _isSelectionMode,
            onTapTransaction: (tx) =>
                _isSelectionMode ? _toggleSelection(tx) : _openEdit(tx),
            onLongPressTransaction: (tx) =>
                _isSelectionMode ? _toggleSelection(tx) : _enterSelectionMode(tx),
          ),
      ],
    );
  }

  Widget _buildContent({
    required AsyncValue<List<FinanceTransaction>> activeTransactions,
    required List<FinanceTransaction> transactions,
    required Map<String, FinanceAccount> accountsById,
    required Map<String, FinanceCategory> categoriesById,
  }) {
    if (activeTransactions.hasError && transactions.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: const [
          FinanceEmptyState(
            icon: Icons.error_outline,
            title: 'No se pudieron cargar los movimientos',
            message: 'Intenta de nuevo en un momento.',
          ),
        ],
      );
    }

    if (activeTransactions.isLoading && transactions.isEmpty) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return switch (_tab) {
      _TransactionsViewTab.daily => _DailyView(
        month: _anchor,
        transactions: transactions,
        accountsById: accountsById,
        categoriesById: categoriesById,
        selectedIds: _selectedIds,
        isSelectionMode: _isSelectionMode,
        onTapTransaction: (tx) =>
            _isSelectionMode ? _toggleSelection(tx) : _openEdit(tx),
        onLongPressTransaction: (tx) =>
            _isSelectionMode ? _toggleSelection(tx) : _enterSelectionMode(tx),
      ),
      _TransactionsViewTab.calendar => _CalendarView(
        month: _anchor,
        transactions: transactions,
        accountsById: accountsById,
        categoriesById: categoriesById,
        onTapTransaction: _openEdit,
      ),
      _TransactionsViewTab.monthly => _MonthlyView(
        key: ValueKey('finance_monthly_${_anchor.year}'),
        year: _anchor.year,
        focusMonth: _anchor.month,
        transactions: transactions,
        accountsById: accountsById,
        categoriesById: categoriesById,
      ),
    };
  }
}

// ── Cabecera y sub-pestañas ──────────────────────────────────

class _SelectionHeader extends StatelessWidget {
  const _SelectionHeader({
    required this.selectedCount,
    required this.onClose,
    required this.onDelete,
    required this.onToggleSelectAll,
    required this.isAllSelected,
  });

  final int selectedCount;
  final VoidCallback onClose;
  final VoidCallback onDelete;
  final VoidCallback onToggleSelectAll;
  final bool isAllSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('finance_selection_header'),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: const BoxDecoration(
        color: FinanceColors.card,
        border: Border(
          bottom: BorderSide(color: FinanceColors.cardBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('finance_selection_close'),
            icon: const Icon(Icons.arrow_back, color: FinanceColors.textPrimary),
            tooltip: 'Salir de edición',
            onPressed: onClose,
          ),
          const SizedBox(width: 8),
          const Text(
            'Editar',
            style: FinanceTextStyles.screenTitle,
          ),
          const Spacer(),
          IconButton(
            key: const Key('finance_batch_delete'),
            icon: const Icon(Icons.delete_outline, color: FinanceColors.expense),
            tooltip: 'Eliminar seleccionados',
            onPressed: onDelete,
          ),
          IconButton(
            key: const Key('finance_select_all_toggle'),
            icon: Icon(
              isAllSelected ? Icons.deselect : Icons.select_all,
              color: FinanceColors.textSecondary,
            ),
            tooltip: isAllSelected ? 'Deseleccionar todo' : 'Seleccionar todo',
            onPressed: onToggleSelectAll,
          ),
        ],
      ),
    );
  }
}

class _SelectionSummaryBar extends StatelessWidget {
  const _SelectionSummaryBar({
    required this.selectedCount,
    required this.totalAmount,
  });

  final int selectedCount;
  final double totalAmount;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('finance_selection_summary_bar'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF281E17),
        border: Border(
          bottom: BorderSide(color: FinanceColors.cardBorder, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$selectedCount Seleccionado.',
            style: FinanceTextStyles.body.copyWith(
              fontWeight: FontWeight.w600,
              color: FinanceColors.textPrimary,
            ),
          ),
          Text(
            FinanceFormatters.formatMoney(totalAmount),
            style: FinanceTextStyles.body.copyWith(
              fontWeight: FontWeight.w700,
              color: FinanceColors.income,
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodHeader extends StatelessWidget {
  const _PeriodHeader({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.isYear,
    required this.filtering,
    required this.filterCount,
    required this.searchOpen,
    required this.onSearch,
    required this.onFilter,
    this.onEditMode,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool isYear;
  final bool filtering;
  final int filterCount;
  final bool searchOpen;
  final VoidCallback onSearch;
  final VoidCallback onFilter;
  final VoidCallback? onEditMode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
      child: Row(
        children: [
          if (!filtering)
            IconButton(
              key: const Key('finance_period_previous'),
              onPressed: onPrevious,
              tooltip: isYear ? 'Año anterior' : 'Mes anterior',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_left, size: 24),
            )
          else
            const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              key: const Key('finance_period_label'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: filtering ? TextAlign.left : TextAlign.center,
              style: FinanceTextStyles.screenTitle.copyWith(
                fontSize: filtering ? 17 : 19,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!filtering)
            IconButton(
              key: const Key('finance_period_next'),
              onPressed: onNext,
              tooltip: isYear ? 'Año siguiente' : 'Mes siguiente',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_right, size: 24),
            ),
          IconButton(
            key: const Key('finance_search_toggle'),
            onPressed: onSearch,
            tooltip: searchOpen ? 'Cerrar búsqueda' : 'Buscar movimientos',
            visualDensity: VisualDensity.compact,
            icon: Icon(searchOpen ? Icons.search_off : Icons.search, size: 20),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                key: const Key('finance_filter_button'),
                onPressed: onFilter,
                tooltip: 'Filtrar movimientos',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.tune,
                  size: 20,
                  color: filterCount > 0
                      ? FinanceColors.fab
                      : FinanceColors.textSecondary,
                ),
              ),
              if (filterCount > 0)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    key: const Key('finance_filter_badge'),
                    width: 15,
                    height: 15,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: FinanceColors.fab,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$filterCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (onEditMode != null)
            IconButton(
              key: const Key('finance_edit_mode_toggle'),
              onPressed: onEditMode,
              tooltip: 'Seleccionar movimientos',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.checklist,
                size: 20,
                color: FinanceColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClose,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: TextField(
        key: const Key('finance_search_field'),
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        style: FinanceTextStyles.body.copyWith(fontSize: 13.5),
        decoration: InputDecoration(
          hintText: 'Buscar en nota o descripción',
          prefixIcon: const Icon(Icons.search, size: 18),
          suffixIcon: IconButton(
            key: const Key('finance_search_clear'),
            onPressed: onClose,
            tooltip: 'Cerrar búsqueda',
            icon: const Icon(Icons.close, size: 17),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
      ),
    );
  }
}

class _FilterResultsBar extends StatelessWidget {
  const _FilterResultsBar({
    required this.count,
    required this.activeFilterCount,
    required this.onClear,
  });

  final int count;
  final int activeFilterCount;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('finance_filter_results_bar'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: FinanceColors.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.filter_alt_outlined, size: 15),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              activeFilterCount == 0
                  ? '$count ${count == 1 ? 'resultado' : 'resultados'}'
                  : '$count ${count == 1 ? 'resultado' : 'resultados'} · '
                        '$activeFilterCount filtro'
                        '${activeFilterCount == 1 ? '' : 's'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FinanceTextStyles.caption.copyWith(fontSize: 11.5),
            ),
          ),
          TextButton(
            key: const Key('finance_filter_clear_all'),
            onPressed: onClear,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
  }
}

class _TransactionsTabBar extends StatelessWidget {
  const _TransactionsTabBar({required this.selected, required this.onSelected});

  final _TransactionsViewTab selected;
  final ValueChanged<_TransactionsViewTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: FinanceColors.divider)),
      ),
      child: Row(
        children: [
          for (final tab in _TransactionsViewTab.values)
            Expanded(
              child: _TransactionsTabButton(
                tab: tab,
                selected: tab == selected,
                onTap: () => onSelected(tab),
              ),
            ),
        ],
      ),
    );
  }
}

class _TransactionsTabButton extends StatelessWidget {
  const _TransactionsTabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _TransactionsViewTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: InkWell(
        key: ValueKey('finance_view_tab_${tab.name}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tab.label,
                style: FinanceTextStyles.caption.copyWith(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? FinanceColors.textPrimary
                      : FinanceColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 34,
                height: 2.5,
                decoration: BoxDecoration(
                  color: selected ? FinanceColors.fab : Colors.transparent,
                  borderRadius: BorderRadius.zero,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _TransactionsViewTab {
  daily('Diario'),
  calendar('Calendario'),
  monthly('Mensual');

  const _TransactionsViewTab(this.label);

  final String label;
}

// ── Vista Diario ─────────────────────────────────────────────

class _DailyView extends StatelessWidget {
  const _DailyView({
    required this.month,
    required this.transactions,
    required this.accountsById,
    required this.categoriesById,
    this.selectedIds = const <String>{},
    this.isSelectionMode = false,
    this.onTapTransaction,
    this.onLongPressTransaction,
  });

  final DateTime month;
  final List<FinanceTransaction> transactions;
  final Map<String, FinanceAccount> accountsById;
  final Map<String, FinanceCategory> categoriesById;
  final Set<String> selectedIds;
  final bool isSelectionMode;
  final ValueChanged<FinanceTransaction>? onTapTransaction;
  final ValueChanged<FinanceTransaction>? onLongPressTransaction;

  @override
  Widget build(BuildContext context) {
    final groups = financeGroupByDay(transactions);

    if (groups.isEmpty) {
      return ListView(
        key: PageStorageKey('finance_daily_${month.year}_${month.month}'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          FinanceEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Sin movimientos en ${financeMonthYearLabel(month)}',
            message:
                'Los movimientos que registres aparecerán agrupados por día '
                'con su categoría, nota, cuenta y monto.',
          ),
        ],
      );
    }

    return ListView(
      key: PageStorageKey('finance_daily_${month.year}_${month.month}'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        for (final group in groups)
          _DaySection(
            group: group,
            accountsById: accountsById,
            categoriesById: categoriesById,
            selectedIds: selectedIds,
            isSelectionMode: isSelectionMode,
            onTapTransaction: onTapTransaction,
            onLongPressTransaction: onLongPressTransaction,
          ),
      ],
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.group,
    required this.accountsById,
    required this.categoriesById,
    this.selectedIds = const <String>{},
    this.isSelectionMode = false,
    this.onTapTransaction,
    this.onLongPressTransaction,
  });

  final FinanceDayGroup group;
  final Map<String, FinanceAccount> accountsById;
  final Map<String, FinanceCategory> categoriesById;
  final Set<String> selectedIds;
  final bool isSelectionMode;
  final ValueChanged<FinanceTransaction>? onTapTransaction;
  final ValueChanged<FinanceTransaction>? onLongPressTransaction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: ValueKey('finance_day_${_dateKey(group.day)}'),
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DayHeader(group: group),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: FinanceColors.card,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: FinanceColors.cardBorder, width: 1),
            ),
            child: Column(
              children: [
                for (var i = 0; i < group.transactions.length; i++) ...[
                  _TransactionRow(
                    transaction: group.transactions[i],
                    account: accountsById[group.transactions[i].accountId],
                    toAccount: accountsById[group.transactions[i].toAccountId],
                    category: categoriesById[group.transactions[i].categoryId],
                    selected: selectedIds.contains(group.transactions[i].id),
                    isSelectionMode: isSelectionMode,
                    onTap: onTapTransaction == null
                        ? null
                        : () => onTapTransaction!(group.transactions[i]),
                    onLongPress: onLongPressTransaction == null
                        ? null
                        : () => onLongPressTransaction!(group.transactions[i]),
                  ),
                  if (i < group.transactions.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 0.5,
                      indent: 58,
                      endIndent: 12,
                      color: FinanceColors.divider,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.group});

  final FinanceDayGroup group;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          '${group.day.day}',
          style: FinanceTextStyles.screenTitle.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: FinanceColors.card,
                borderRadius: BorderRadius.zero,
                border: Border.all(color: FinanceColors.cardBorder, width: 1),
              ),
              child: Text(
                financeWeekdayLabel(group.day),
                style: FinanceTextStyles.muted.copyWith(
                  color: FinanceColors.textSecondary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              financeDayMonthLabel(group.day),
              style: FinanceTextStyles.muted,
            ),
          ],
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _DayAmount(
                prefix: '+',
                value: group.totals.income,
                color: FinanceColors.income,
              ),
              const SizedBox(height: 2),
              _DayAmount(
                prefix: '−',
                value: group.totals.expense,
                color: FinanceColors.expense,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayAmount extends StatelessWidget {
  const _DayAmount({
    required this.prefix,
    required this.value,
    required this.color,
  });

  final String prefix;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          '$prefix ${FinanceFormatters.formatMoney(value)}',
          maxLines: 1,
          style: FinanceTextStyles.amount.copyWith(
            color: color,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.account,
    required this.toAccount,
    required this.category,
    this.selected = false,
    this.isSelectionMode = false,
    this.onTap,
    this.onLongPress,
  });

  final FinanceTransaction transaction;
  final FinanceAccount? account;
  final FinanceAccount? toAccount;
  final FinanceCategory? category;
  final bool selected;
  final bool isSelectionMode;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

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
    final note = transaction.note?.trim();
    final accountLabel = _accountLabel(transaction, account, toAccount);
    final icon = category?.icon ?? (transaction.isTransfer ? '⇄' : '•');
    final categoryColor = _colorFromHex(
      category?.color,
      transaction.isTransfer
          ? FinanceColors.chartTeal
          : FinanceColors.chartCoral,
    );

    return Material(
      color: selected ? const Color(0xFF381F17) : Colors.transparent,
      child: InkWell(
        key: ValueKey('finance_transaction_${transaction.id}'),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          decoration: selected
              ? const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: FinanceColors.fab, width: 3),
                  ),
                )
              : null,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isSelectionMode) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: Icon(
                    selected ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 20,
                    color: selected
                        ? FinanceColors.fab
                        : FinanceColors.textSecondary,
                  ),
                ),
              ],
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: categoryColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.zero,
                ),
                child: Text(
                  icon,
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
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (note != null && note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FinanceTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      accountLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FinanceTextStyles.muted.copyWith(
                        fontSize: 10.5,
                        color: FinanceColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 126),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    FinanceFormatters.formatMoney(transaction.amount),
                    maxLines: 1,
                    style: FinanceTextStyles.amount.copyWith(
                      color: amountColor,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Vista Calendario ─────────────────────────────────────────

class _CalendarView extends StatelessWidget {
  const _CalendarView({
    required this.month,
    required this.transactions,
    required this.accountsById,
    required this.categoriesById,
    this.onTapTransaction,
  });

  final DateTime month;
  final List<FinanceTransaction> transactions;
  final Map<String, FinanceAccount> accountsById;
  final Map<String, FinanceCategory> categoriesById;
  final ValueChanged<FinanceTransaction>? onTapTransaction;

  @override
  Widget build(BuildContext context) {
    final groupsByDay = {
      for (final group in financeGroupByDay(transactions)) group.day: group,
    };
    final cells = financeCalendarCells(year: month.year, month: month.month);

    return ListView(
      key: PageStorageKey('finance_calendar_${month.year}_${month.month}'),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      children: [
        const _CalendarWeekdayHeader(),
        const SizedBox(height: 6),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.zero,
            border: Border.all(color: FinanceColors.cardBorder, width: 1),
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: cells.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 78,
            ),
            itemBuilder: (context, index) {
              final date = cells[index];
              if (date == null) {
                return const _CalendarBorder();
              }
              final group = groupsByDay[date];
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('finance_calendar_day_${_dateKey(date)}'),
                  onTap: group == null
                      ? null
                      : () => _showDayDetail(
                          context,
                          date: date,
                          group: group,
                          accountsById: accountsById,
                          categoriesById: categoriesById,
                          onTapTransaction: onTapTransaction,
                        ),
                  child: Container(
                    decoration: _calendarCellDecoration,
                    padding: const EdgeInsets.fromLTRB(3, 3, 3, 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.1,
                            fontWeight: FontWeight.w600,
                            color: _calendarDayColor(index),
                          ),
                        ),
                        if (group != null) ...[
                          const SizedBox(height: 2),
                          _CalendarAmount(
                            value: group.totals.income,
                            color: FinanceColors.income,
                          ),
                          _CalendarAmount(
                            value: group.totals.expense,
                            color: FinanceColors.expense,
                          ),
                          _CalendarAmount(
                            value: group.totals.balance,
                            color: FinanceColors.textSecondary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          transactions.isEmpty
              ? 'No hay movimientos en ${financeMonthYearLabel(month)}.'
              : 'Toca un día con movimientos para ver el detalle.',
          style: FinanceTextStyles.caption,
        ),
      ],
    );
  }

  Color _calendarDayColor(int index) {
    if (index % 7 == 0) return FinanceColors.expense;
    if (index % 7 == 6) return FinanceColors.income;
    return FinanceColors.textPrimary;
  }
}

class _CalendarWeekdayHeader extends StatelessWidget {
  const _CalendarWeekdayHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < financeWeekdayHeaders.length; i++)
          Expanded(
            child: Text(
              financeWeekdayHeaders[i],
              textAlign: TextAlign.center,
              style: FinanceTextStyles.caption.copyWith(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: switch (i) {
                  0 => FinanceColors.expense,
                  6 => FinanceColors.income,
                  _ => FinanceColors.textSecondary,
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _CalendarBorder extends StatelessWidget {
  const _CalendarBorder();

  @override
  Widget build(BuildContext context) {
    return Container(decoration: _calendarCellDecoration);
  }
}

const BoxDecoration _calendarCellDecoration = BoxDecoration(
  border: Border(
    right: BorderSide(color: FinanceColors.divider, width: 0.5),
    bottom: BorderSide(color: FinanceColors.divider, width: 0.5),
  ),
);

class _CalendarAmount extends StatelessWidget {
  const _CalendarAmount({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          FinanceFormatters.formatMoney(value),
          maxLines: 1,
          style: TextStyle(
            fontSize: 8.5,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

Future<void> _showDayDetail(
  BuildContext context, {
  required DateTime date,
  required FinanceDayGroup group,
  required Map<String, FinanceAccount> accountsById,
  required Map<String, FinanceCategory> categoriesById,
  ValueChanged<FinanceTransaction>? onTapTransaction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: FinanceColors.card,
    builder: (_) => _DayDetailSheet(
      date: date,
      group: group,
      accountsById: accountsById,
      categoriesById: categoriesById,
      onTapTransaction: onTapTransaction,
    ),
  );
}

class _DayDetailSheet extends StatelessWidget {
  const _DayDetailSheet({
    required this.date,
    required this.group,
    required this.accountsById,
    required this.categoriesById,
    this.onTapTransaction,
  });

  final DateTime date;
  final FinanceDayGroup group;
  final Map<String, FinanceAccount> accountsById;
  final Map<String, FinanceCategory> categoriesById;
  final ValueChanged<FinanceTransaction>? onTapTransaction;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return ConstrainedBox(
      key: const Key('finance_day_detail_sheet'),
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 38,
            height: 3,
            decoration: const BoxDecoration(
              color: FinanceColors.cardBorder,
              borderRadius: BorderRadius.zero,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detalle del día',
                        style: FinanceTextStyles.sectionTitle,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        financeLongDateLabel(date),
                        style: FinanceTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('finance_day_detail_close'),
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Cerrar',
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FinanceMetricsBanner(
              metrics: [
                FinanceMetric(
                  label: 'Ingresos',
                  value: group.totals.income,
                  color: FinanceColors.income,
                ),
                FinanceMetric(
                  label: 'Gastos',
                  value: group.totals.expense,
                  color: FinanceColors.expense,
                ),
                FinanceMetric(
                  label: 'Balance',
                  value: group.totals.balance,
                  color: group.totals.balance < 0
                      ? FinanceColors.expense
                      : FinanceColors.balanceNeutral,
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 16),
              itemCount: group.transactions.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                thickness: 0.5,
                indent: 58,
                endIndent: 12,
                color: FinanceColors.divider,
              ),
              itemBuilder: (context, index) {
                final transaction = group.transactions[index];
                return _TransactionRow(
                  transaction: transaction,
                  account: accountsById[transaction.accountId],
                  toAccount: accountsById[transaction.toAccountId],
                  category: categoriesById[transaction.categoryId],
                  onTap: onTapTransaction == null
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          onTapTransaction!(transaction);
                        },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Vista Mensual ────────────────────────────────────────────

class _MonthlyView extends StatefulWidget {
  const _MonthlyView({
    super.key,
    required this.year,
    required this.focusMonth,
    required this.transactions,
    required this.accountsById,
    required this.categoriesById,
  });

  final int year;
  final int focusMonth;
  final List<FinanceTransaction> transactions;
  final Map<String, FinanceAccount> accountsById;
  final Map<String, FinanceCategory> categoriesById;

  @override
  State<_MonthlyView> createState() => _MonthlyViewState();
}

class _MonthlyViewState extends State<_MonthlyView> {
  late int? _expandedMonth;

  @override
  void initState() {
    super.initState();
    _expandedMonth = widget.focusMonth;
  }

  @override
  Widget build(BuildContext context) {
    final months = financeMonthsOfYear(
      year: widget.year,
      transactions: widget.transactions,
    );

    return ListView(
      key: PageStorageKey('finance_monthly_${widget.year}'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        for (final month in months)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _MonthCard(
              summary: month,
              expanded: _expandedMonth == month.month,
              onTap: () {
                setState(() {
                  _expandedMonth = _expandedMonth == month.month
                      ? null
                      : month.month;
                });
              },
            ),
          ),
      ],
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.summary,
    required this.expanded,
    required this.onTap,
  });

  final FinanceMonthSummary summary;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final balanceColor = summary.totals.balance < 0
        ? FinanceColors.expense
        : FinanceColors.textSecondary;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: FinanceColors.cardBorder, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('finance_month_${summary.month}'),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
                child: Row(
                  children: [
                    SizedBox(
                      width: 42,
                      child: Text(
                        financeMonthShortNames[summary.month - 1],
                        style: FinanceTextStyles.sectionTitle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: _MonthMetric(
                              label: 'Ing',
                              value: summary.totals.income,
                              color: FinanceColors.income,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _MonthMetric(
                              label: 'Gas',
                              value: summary.totals.expense,
                              color: FinanceColors.expense,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _MonthMetric(
                              label: 'Bal',
                              value: summary.totals.balance,
                              color: balanceColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: FinanceColors.textSecondary,
                    ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 170),
                alignment: Alignment.topCenter,
                child: expanded
                    ? _MonthWeeks(summary: summary)
                    : const SizedBox(width: double.infinity, height: 0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthMetric extends StatelessWidget {
  const _MonthMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: FinanceTextStyles.muted.copyWith(fontSize: 8.5)),
        const SizedBox(height: 1),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              FinanceFormatters.formatMoney(value),
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthWeeks extends StatelessWidget {
  const _MonthWeeks({required this.summary});

  final FinanceMonthSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: const BoxDecoration(
        color: FinanceColors.cardSubtle,
        border: Border(top: BorderSide(color: FinanceColors.divider)),
      ),
      child: Column(
        children: [
          const _WeekHeader(),
          for (final week in summary.weeks)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 82,
                    child: Text(
                      week.rangeLabel,
                      style: FinanceTextStyles.muted.copyWith(fontSize: 9.5),
                    ),
                  ),
                  Expanded(
                    child: _WeekAmount(
                      value: week.totals.income,
                      color: FinanceColors.income,
                    ),
                  ),
                  Expanded(
                    child: _WeekAmount(
                      value: week.totals.expense,
                      color: FinanceColors.expense,
                    ),
                  ),
                  Expanded(
                    child: _WeekAmount(
                      value: week.totals.balance,
                      color: week.totals.balance < 0
                          ? FinanceColors.expense
                          : FinanceColors.textSecondary,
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

class _WeekHeader extends StatelessWidget {
  const _WeekHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 82,
          child: Text('Semana', style: FinanceTextStyles.muted),
        ),
        for (final label in const ['Ing', 'Gas', 'Bal'])
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.right,
              style: FinanceTextStyles.muted.copyWith(fontSize: 8.5),
            ),
          ),
      ],
    );
  }
}

class _WeekAmount extends StatelessWidget {
  const _WeekAmount({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          FinanceFormatters.formatMoney(value),
          maxLines: 1,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

// ── Utilidades de presentación ───────────────────────────────

String _dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String _accountLabel(
  FinanceTransaction transaction,
  FinanceAccount? account,
  FinanceAccount? toAccount,
) {
  final from = account?.name ?? 'Cuenta';
  if (!transaction.isTransfer) return from;
  final to = toAccount?.name ?? 'Cuenta';
  return '$from → $to';
}

Color _colorFromHex(String? hex, Color fallback) {
  if (hex == null) return fallback;
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  if (value == null) return fallback;
  return Color(0xFF000000 | value);
}
