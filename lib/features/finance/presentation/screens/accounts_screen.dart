import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/finance_formatters.dart';
import '../../data/repositories/finance_account_repository.dart';
import '../../data/repositories/finance_exceptions.dart';
import '../../domain/finance_account.dart';
import '../../domain/money.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';
import '../widgets/finance_empty_state.dart';
import '../widgets/finance_metrics_banner.dart';

/// Pantalla de Cuentas y Saldos.
///
/// Muestra el patrimonio en tres métricas, agrupa las cuentas visibles por
/// tipo y concentra las operaciones de gestión en el menú de tres puntos.
/// Las cuentas ocultas no aparecen en la lista ni suman al patrimonio, pero
/// siguen disponibles en “Mostrar/Ocultar” para volver a activarlas.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  bool _isReordering = false;
  List<FinanceAccount> _reorderAccounts = const [];
  Future<void> _pendingOrderWrite = Future<void>.value();

  Future<void> _openAddDialog() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const _AccountFormDialog(),
    );
    if (created == true && mounted) {
      _showMessage('Cuenta creada.');
    }
  }

  Future<void> _openEditDialog(FinanceAccount account) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AccountFormDialog(account: account),
    );
    if (saved == true && mounted) {
      _showMessage('Cuenta actualizada.');
    }
  }

  Future<void> _openVisibilityDialog(List<FinanceAccount> accounts) {
    return showDialog<void>(
      context: context,
      builder: (_) => _VisibilityDialog(accounts: accounts),
    );
  }

  Future<void> _openDeleteDialog(List<FinanceAccount> accounts) {
    return showDialog<void>(
      context: context,
      builder: (_) => _DeleteAccountsDialog(accounts: accounts),
    );
  }

  void _handleMenuAction(
    _AccountMenuAction action,
    List<FinanceAccount> accounts,
  ) {
    switch (action) {
      case _AccountMenuAction.add:
        _openAddDialog();
      case _AccountMenuAction.visibility:
        _openVisibilityDialog(accounts);
      case _AccountMenuAction.delete:
        _openDeleteDialog(accounts);
      case _AccountMenuAction.reorder:
        _startReordering(accounts);
    }
  }

  void _startReordering(List<FinanceAccount> accounts) {
    if (accounts.length < 2) return;
    setState(() {
      _reorderAccounts = List<FinanceAccount>.of(accounts);
      _isReordering = true;
    });
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final moved = _reorderAccounts.removeAt(oldIndex);
      _reorderAccounts.insert(newIndex, moved);
    });

    final orderedIds = _reorderAccounts
        .map((account) => account.id)
        .toList(growable: false);
    final repository = ref.read(financeAccountRepositoryProvider);

    // Una escritura encadenada evita que dos drags rápidos terminen
    // guardando el orden anterior si las transacciones de Drift se solapan.
    _pendingOrderWrite = _pendingOrderWrite
        .catchError((Object _) {})
        .then((_) => repository.reorder(orderedIds))
        .catchError((Object error) {
          if (mounted) _showMessage(_financeErrorMessage(error));
        });
  }

  Future<void> _finishReordering() async {
    await _pendingOrderWrite;
    if (!mounted) return;
    setState(() => _isReordering = false);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(financeAllAccountsProvider);
    final allAccounts = accountsAsync.valueOrNull ?? const <FinanceAccount>[];
    final visibleAccounts = allAccounts
        .where((account) => !account.isHidden)
        .toList(growable: false);

    return Column(
      key: const Key('accounts_screen'),
      children: [
        _AccountsHeader(
          isReordering: _isReordering,
          accountCount: allAccounts.length,
          onMenuAction: (action) => _handleMenuAction(action, allAccounts),
          onFinishReorder: _finishReordering,
        ),
        Expanded(
          child: _isReordering
              ? _ReorderAccountsView(
                  accounts: _reorderAccounts,
                  onReorder: _onReorder,
                )
              : _AccountsContent(
                  accountsAsync: accountsAsync,
                  allAccounts: allAccounts,
                  visibleAccounts: visibleAccounts,
                  onEdit: _openEditDialog,
                  onShowHidden: () => _openVisibilityDialog(allAccounts),
                ),
        ),
      ],
    );
  }
}

// ── Cabecera y menú ──────────────────────────────────────────

enum _AccountMenuAction { add, visibility, delete, reorder }

class _AccountsHeader extends StatelessWidget {
  const _AccountsHeader({
    required this.isReordering,
    required this.accountCount,
    required this.onMenuAction,
    required this.onFinishReorder,
  });

  final bool isReordering;
  final int accountCount;
  final ValueChanged<_AccountMenuAction> onMenuAction;
  final VoidCallback onFinishReorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 4, isReordering ? 10 : 4, 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: FinanceColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cuentas', style: FinanceTextStyles.screenTitle),
                const SizedBox(height: 2),
                Text(
                  isReordering
                      ? 'Arrastra para ajustar el orden'
                      : 'Tu patrimonio en pesos colombianos',
                  style: FinanceTextStyles.caption,
                ),
              ],
            ),
          ),
          if (isReordering)
            TextButton(
              key: const Key('accounts_reorder_done'),
              onPressed: onFinishReorder,
              child: const Text('Listo'),
            )
          else ...[
            IconButton(
              key: const Key('accounts_stats'),
              tooltip: 'Estadísticas totales',
              onPressed: () => context.push('/finance/stats/total'),
              icon: const Icon(Icons.bar_chart),
            ),
            PopupMenuButton<_AccountMenuAction>(
              key: const Key('accounts_menu'),
              tooltip: 'Opciones de cuentas',
              icon: const Icon(Icons.more_vert),
              onSelected: onMenuAction,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  key: Key('accounts_menu_add'),
                  value: _AccountMenuAction.add,
                  child: _MenuLabel(icon: Icons.add, label: 'Añadir'),
                ),
                PopupMenuItem(
                  key: const Key('accounts_menu_visibility'),
                  value: _AccountMenuAction.visibility,
                  enabled: accountCount > 0,
                  child: const _MenuLabel(
                    icon: Icons.visibility_outlined,
                    label: 'Mostrar/Ocultar',
                  ),
                ),
                PopupMenuItem(
                  key: const Key('accounts_menu_delete'),
                  value: _AccountMenuAction.delete,
                  enabled: accountCount > 0,
                  child: const _MenuLabel(
                    icon: Icons.delete_outline,
                    label: 'Eliminar',
                  ),
                ),
                PopupMenuItem(
                  key: const Key('accounts_menu_reorder'),
                  value: _AccountMenuAction.reorder,
                  enabled: accountCount > 1,
                  child: const _MenuLabel(
                    icon: Icons.swap_vert,
                    label: 'Modificar órdenes',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: FinanceColors.textSecondary),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FinanceTextStyles.body,
          ),
        ),
      ],
    );
  }
}

// ── Contenido normal ─────────────────────────────────────────

class _AccountsContent extends StatelessWidget {
  const _AccountsContent({
    required this.accountsAsync,
    required this.allAccounts,
    required this.visibleAccounts,
    required this.onEdit,
    required this.onShowHidden,
  });

  final AsyncValue<List<FinanceAccount>> accountsAsync;
  final List<FinanceAccount> allAccounts;
  final List<FinanceAccount> visibleAccounts;
  final ValueChanged<FinanceAccount> onEdit;
  final VoidCallback onShowHidden;

  @override
  Widget build(BuildContext context) {
    final totals = _AccountTotals.fromAccounts(visibleAccounts);

    return ListView(
      key: const Key('accounts_list'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        FinanceMetricsBanner(
          key: const Key('accounts_summary'),
          metrics: [
            FinanceMetric(
              label: 'Capital',
              value: totals.capital,
              color: FinanceColors.income,
            ),
            FinanceMetric(
              label: 'A deber',
              value: totals.debt,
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
        if (accountsAsync.isLoading && allAccounts.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 52),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (accountsAsync.hasError && allAccounts.isEmpty)
          const FinanceEmptyState(
            icon: Icons.error_outline,
            title: 'No se pudieron cargar las cuentas',
            message: 'Intenta de nuevo en un momento.',
          )
        else if (allAccounts.isEmpty)
          const FinanceEmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Aún no hay cuentas',
            message:
                'Usa el menú ⋮ y elige Añadir para crear tu primera '
                'cuenta de efectivo, banco o tarjeta.',
          )
        else if (visibleAccounts.isEmpty)
          FinanceEmptyState(
            icon: Icons.visibility_off_outlined,
            title: 'Todas las cuentas están ocultas',
            message:
                'Usa Mostrar/Ocultar para volver a ver tus cuentas y '
                'sumarlas al patrimonio.',
            action: TextButton(
              key: const Key('accounts_show_hidden'),
              onPressed: onShowHidden,
              child: const Text('Mostrar cuentas'),
            ),
          )
        else ...[
          ..._buildAccountGroups(visibleAccounts, onEdit),
          const SizedBox(height: 4),
          Text(
            'Toca una cuenta para editarla.',
            style: FinanceTextStyles.muted.copyWith(
              color: FinanceColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

List<Widget> _buildAccountGroups(
  List<FinanceAccount> accounts,
  ValueChanged<FinanceAccount> onEdit,
) {
  final widgets = <Widget>[];

  for (final type in FinanceAccountType.values) {
    final group = accounts.where((account) => account.type == type).toList()
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
      });
    if (group.isEmpty) continue;

    widgets
      ..add(
        _GroupLabel(
          key: ValueKey('accounts_group_${type.name}'),
          label: _accountGroupLabel(type),
          count: group.length,
        ),
      )
      ..add(const SizedBox(height: 7));
    for (final account in group) {
      widgets
        ..add(_AccountTile(account: account, onTap: () => onEdit(account)))
        ..add(const SizedBox(height: 8));
    }
    widgets.add(const SizedBox(height: 4));
  }

  return widgets;
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({super.key, required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label.toUpperCase(),
          style: FinanceTextStyles.caption.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: FinanceColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 0.5, color: FinanceColors.divider)),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: FinanceTextStyles.muted.copyWith(
            color: FinanceColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account, required this.onTap});

  final FinanceAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCard = account.type == FinanceAccountType.card;
    final accent = _accountAccent(account.type);

    return Container(
      key: ValueKey('account_row_${account.id}'),
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _accountIcon(account.type),
                    size: 19,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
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
                          if (!isCard) ...[
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 138),
                              child: _BalanceAmount(
                                value: account.currentBalance,
                                color: _balanceColor(account.currentBalance),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      if (isCard)
                        _CardBalanceDetails(account: account)
                      else
                        Text(
                          _accountTypeSubtitle(account.type),
                          style: FinanceTextStyles.muted.copyWith(
                            color: FinanceColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceAmount extends StatelessWidget {
  const _BalanceAmount({required this.value, required this.color});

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
          style: FinanceTextStyles.amount.copyWith(color: color, fontSize: 13),
        ),
      ),
    );
  }
}

class _CardBalanceDetails extends StatelessWidget {
  const _CardBalanceDetails({required this.account});

  final FinanceAccount account;

  @override
  Widget build(BuildContext context) {
    final debt = account.currentBalance < 0 ? -account.currentBalance : 0.0;
    final remaining = account.currentBalance > 0 ? account.currentBalance : 0.0;

    return Row(
      children: [
        Expanded(
          child: _CardMetric(
            label: 'Saldo a pagar',
            value: debt,
            color: debt > 0 ? FinanceColors.expense : FinanceColors.textMuted,
          ),
        ),
        Container(
          width: 0.5,
          height: 26,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: FinanceColors.divider,
        ),
        Expanded(
          child: _CardMetric(
            label: 'Saldo restante',
            value: remaining,
            color: remaining > 0
                ? FinanceColors.income
                : FinanceColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _CardMetric extends StatelessWidget {
  const _CardMetric({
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FinanceTextStyles.muted.copyWith(fontSize: 9.5)),
        const SizedBox(height: 1),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              FinanceFormatters.formatMoney(value),
              maxLines: 1,
              style: FinanceTextStyles.amount.copyWith(
                fontSize: 11,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountTotals {
  const _AccountTotals({
    required this.capital,
    required this.debt,
    required this.balance,
  });

  factory _AccountTotals.fromAccounts(List<FinanceAccount> accounts) {
    var capital = 0.0;
    var debt = 0.0;
    for (final account in accounts) {
      if (account.currentBalance >= 0) {
        capital += account.currentBalance;
      } else {
        debt += -account.currentBalance;
      }
    }
    capital = roundMoney(capital);
    debt = roundMoney(debt);
    return _AccountTotals(
      capital: capital,
      debt: debt,
      balance: roundMoney(capital - debt),
    );
  }

  final double capital;
  final double debt;
  final double balance;
}

// ── Reordenamiento ───────────────────────────────────────────

class _ReorderAccountsView extends StatelessWidget {
  const _ReorderAccountsView({required this.accounts, required this.onReorder});

  final List<FinanceAccount> accounts;
  final ReorderCallback onReorder;

  @override
  Widget build(BuildContext context) {
    if (accounts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: FinanceEmptyState(
          icon: Icons.swap_vert,
          title: 'No hay cuentas para ordenar',
          message: 'Crea al menos dos cuentas para usar esta opción.',
        ),
      );
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: FinanceColors.cardSubtle,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: FinanceColors.divider, width: 0.5),
          ),
          child: Text(
            'Mantén presionado el ícono de arrastre y suelta la cuenta en '
            'su nueva posición. Pulsa Listo para terminar.',
            style: FinanceTextStyles.caption,
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            key: const Key('accounts_reorder_list'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            itemCount: accounts.length,
            buildDefaultDragHandles: false,
            onReorderItem: onReorder,
            itemBuilder: (context, index) {
              final account = accounts[index];
              return _ReorderAccountTile(
                key: ValueKey('account_reorder_${account.id}'),
                account: account,
                index: index,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ReorderAccountTile extends StatelessWidget {
  const _ReorderAccountTile({
    super.key,
    required this.account,
    required this.index,
  });

  final FinanceAccount account;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: FinanceColors.card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      child: Row(
        children: [
          Icon(
            _accountIcon(account.type),
            size: 19,
            color: account.isHidden
                ? FinanceColors.textMuted
                : _accountAccent(account.type),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FinanceTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: account.isHidden
                              ? FinanceColors.textSecondary
                              : FinanceColors.textPrimary,
                        ),
                      ),
                    ),
                    if (account.isHidden) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: FinanceColors.cardSubtle,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: FinanceColors.divider,
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          'Oculta',
                          style: FinanceTextStyles.muted.copyWith(
                            fontSize: 8.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  _accountTypeSubtitle(account.type),
                  style: FinanceTextStyles.muted,
                ),
              ],
            ),
          ),
          ReorderableDragStartListener(
            key: ValueKey('account_reorder_handle_${account.id}'),
            index: index,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(
                Icons.drag_handle,
                size: 22,
                color: FinanceColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Diálogo de creación y edición ────────────────────────────

class _AccountFormDialog extends ConsumerStatefulWidget {
  const _AccountFormDialog({this.account});

  final FinanceAccount? account;

  @override
  ConsumerState<_AccountFormDialog> createState() => _AccountFormDialogState();
}

class _AccountFormDialogState extends ConsumerState<_AccountFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late FinanceAccountType _type;
  bool _isSaving = false;
  String? _errorText;

  bool get _isEditing => widget.account != null;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _nameController = TextEditingController(text: account?.name ?? '');
    _balanceController = TextEditingController(
      text: account == null ? '' : _editableBalance(account.initialBalance),
    );
    _type = account?.type ?? FinanceAccountType.cash;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  double? _parseBalance(String raw) {
    var text = raw.trim().replaceAll(' ', '');
    if (text.isEmpty) return 0;
    if (text == '-' || text == '.' || text == ',') return null;

    final hasDot = text.contains('.');
    final hasComma = text.contains(',');
    if (hasDot && hasComma) {
      if (text.lastIndexOf(',') > text.lastIndexOf('.')) {
        text = text.replaceAll('.', '').replaceAll(',', '.');
      } else {
        text = text.replaceAll(',', '');
      }
    } else if (hasDot) {
      if (RegExp(r'^-?\d{1,3}(\.\d{3})+$').hasMatch(text)) {
        text = text.replaceAll('.', '');
      }
    } else if (hasComma) {
      if (RegExp(r'^-?\d{1,3}(,\d{3})+$').hasMatch(text)) {
        text = text.replaceAll(',', '');
      } else {
        text = text.replaceAll(',', '.');
      }
    }

    final value = double.tryParse(text);
    if (value == null || !value.isFinite) return null;
    return roundMoney(value);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final balance = _parseBalance(_balanceController.text);
    if (balance == null) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final repository = ref.read(financeAccountRepositoryProvider);
      final account = widget.account;
      if (account == null) {
        await repository.createAccount(
          name: _nameController.text,
          type: _type,
          initialBalance: balance,
        );
      } else {
        await repository.updateAccount(
          account.id,
          name: _nameController.text,
          type: _type,
          initialBalance: balance,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = _financeErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _parseBalance(_balanceController.text);

    return AlertDialog(
      key: const Key('account_form_dialog'),
      title: Text(_isEditing ? 'Editar cuenta' : 'Nueva cuenta'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('account_name_field'),
                  controller: _nameController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ej: Bancolombia',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'El nombre de la cuenta es obligatorio.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Tipo de cuenta',
                  style: FinanceTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final type in FinanceAccountType.values)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: type == FinanceAccountType.values.last
                                ? 0
                                : 6,
                          ),
                          child: _AccountTypeOption(
                            type: type,
                            selected: _type == type,
                            enabled: !_isSaving,
                            onTap: () => setState(() => _type = type),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('account_initial_balance_field'),
                  controller: _balanceController,
                  enabled: !_isSaving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]')),
                    LengthLimitingTextInputFormatter(18),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Saldo inicial',
                    prefixText: r'$ ',
                    hintText: '0',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    if (_parseBalance(value) == null) {
                      return 'Ingresa un monto válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 5),
                Text(
                  preview == null
                      ? 'Puedes usar valores negativos para representar deudas.'
                      : 'Saldo inicial: ${FinanceFormatters.formatMoney(preview)}',
                  style: FinanceTextStyles.caption,
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Cambiar el saldo inicial ajusta el saldo actual por la '
                    'misma diferencia y conserva tus movimientos.',
                    style: FinanceTextStyles.muted.copyWith(
                      color: FinanceColors.textSecondary,
                    ),
                  ),
                ],
                if (_errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorText!,
                    style: FinanceTextStyles.caption.copyWith(
                      color: FinanceColors.expense,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('account_form_cancel'),
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('account_form_save'),
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(_isEditing ? 'Guardar cambios' : 'Crear cuenta'),
        ),
      ],
    );
  }
}

class _AccountTypeOption extends StatelessWidget {
  const _AccountTypeOption({
    required this.type,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final FinanceAccountType type;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _accountAccent(type);

    return Material(
      color: selected
          ? accent.withValues(alpha: 0.16)
          : FinanceColors.cardSubtle,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('account_type_${type.name}'),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? accent : FinanceColors.divider,
              width: selected ? 1.2 : 0.5,
            ),
          ),
          child: Column(
            children: [
              Icon(
                _accountIcon(type),
                size: 18,
                color: selected ? accent : FinanceColors.textSecondary,
              ),
              const SizedBox(height: 3),
              Text(
                _accountShortTypeLabel(type),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FinanceTextStyles.muted.copyWith(
                  fontSize: 9.5,
                  color: selected
                      ? FinanceColors.textPrimary
                      : FinanceColors.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Mostrar/Ocultar ──────────────────────────────────────────

class _VisibilityDialog extends ConsumerStatefulWidget {
  const _VisibilityDialog({required this.accounts});

  final List<FinanceAccount> accounts;

  @override
  ConsumerState<_VisibilityDialog> createState() => _VisibilityDialogState();
}

class _VisibilityDialogState extends ConsumerState<_VisibilityDialog> {
  late List<FinanceAccount> _accounts;
  final Set<String> _busyIds = <String>{};
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _accounts = List<FinanceAccount>.of(widget.accounts);
  }

  Future<void> _toggle(FinanceAccount account, bool visible) async {
    if (_busyIds.contains(account.id)) return;
    final updated = account.copyWith(isHidden: !visible);
    final index = _accounts.indexWhere((item) => item.id == account.id);
    if (index < 0) return;

    setState(() {
      _accounts[index] = updated;
      _busyIds.add(account.id);
      _errorText = null;
    });

    try {
      await ref
          .read(financeAccountRepositoryProvider)
          .setHidden(account.id, !visible);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _accounts[index] = account;
        _errorText = _financeErrorMessage(error);
      });
    } finally {
      if (mounted) setState(() => _busyIds.remove(account.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('account_visibility_dialog'),
      title: const Text('Mostrar u ocultar'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Las cuentas ocultas no aparecen en la lista ni suman al '
              'patrimonio. Puedes volver a mostrarlas cuando quieras.',
              style: FinanceTextStyles.caption,
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: FinanceTextStyles.caption.copyWith(
                  color: FinanceColors.expense,
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (_accounts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'No hay cuentas para mostrar u ocultar.',
                  textAlign: TextAlign.center,
                  style: FinanceTextStyles.caption,
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 330),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _accounts.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: FinanceColors.divider),
                  itemBuilder: (context, index) {
                    final account = _accounts[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Icon(
                            _accountIcon(account.type),
                            size: 18,
                            color: account.isHidden
                                ? FinanceColors.textMuted
                                : _accountAccent(account.type),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  account.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FinanceTextStyles.body.copyWith(
                                    fontSize: 13,
                                    color: account.isHidden
                                        ? FinanceColors.textSecondary
                                        : FinanceColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  account.isHidden ? 'Oculta' : 'Visible',
                                  style: FinanceTextStyles.muted,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            key: ValueKey('account_visibility_${account.id}'),
                            value: !account.isHidden,
                            onChanged: _busyIds.contains(account.id)
                                ? null
                                : (visible) => _toggle(account, visible),
                            activeTrackColor: FinanceColors.income,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('account_visibility_done'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Listo'),
        ),
      ],
    );
  }
}

// ── Eliminar cuentas ─────────────────────────────────────────

class _DeleteAccountsDialog extends ConsumerStatefulWidget {
  const _DeleteAccountsDialog({required this.accounts});

  final List<FinanceAccount> accounts;

  @override
  ConsumerState<_DeleteAccountsDialog> createState() =>
      _DeleteAccountsDialogState();
}

class _DeleteAccountsDialogState extends ConsumerState<_DeleteAccountsDialog> {
  late List<FinanceAccount> _accounts;
  String? _deletingId;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _accounts = List<FinanceAccount>.of(widget.accounts);
  }

  Future<void> _confirmDelete(FinanceAccount account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('account_delete_confirm_dialog'),
        title: const Text('Eliminar cuenta'),
        content: Text(
          '¿Eliminar “${account.name}”? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            key: const Key('account_delete_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('account_delete_confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: FinanceColors.expense,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _deletingId = account.id;
      _errorText = null;
    });

    try {
      await ref
          .read(financeAccountRepositoryProvider)
          .deleteAccount(account.id);
      if (!mounted) return;
      setState(() {
        _accounts.removeWhere((item) => item.id == account.id);
        _deletingId = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _deletingId = null;
        _errorText = _financeErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('account_delete_dialog'),
      title: const Text('Eliminar cuentas'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Solo se pueden eliminar cuentas sin movimientos asociados.',
              style: FinanceTextStyles.caption,
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: FinanceTextStyles.caption.copyWith(
                  color: FinanceColors.expense,
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (_accounts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'No hay cuentas para eliminar.',
                  textAlign: TextAlign.center,
                  style: FinanceTextStyles.caption,
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 330),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _accounts.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: FinanceColors.divider),
                  itemBuilder: (context, index) {
                    final account = _accounts[index];
                    final isDeleting = _deletingId == account.id;
                    return Row(
                      children: [
                        Icon(
                          _accountIcon(account.type),
                          size: 18,
                          color: FinanceColors.textSecondary,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            account.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FinanceTextStyles.body.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ),
                        IconButton(
                          key: ValueKey('account_delete_button_${account.id}'),
                          tooltip: 'Eliminar ${account.name}',
                          onPressed: _deletingId == null
                              ? () => _confirmDelete(account)
                              : null,
                          icon: isDeleting
                              ? const SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: FinanceColors.expense,
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('account_delete_done'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Listo'),
        ),
      ],
    );
  }
}

// ── Utilidades de cuentas ────────────────────────────────────

String _editableBalance(double value) {
  final fixed = value.toStringAsFixed(2);
  return fixed.endsWith('.00') ? fixed.substring(0, fixed.length - 3) : fixed;
}

String _financeErrorMessage(Object error) {
  if (error is FinanceValidationException) return error.message;
  if (error is FinanceEntityInUseException) return error.message;
  return 'No se pudo completar la operación. Intenta de nuevo.';
}

String _accountGroupLabel(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => 'Efectivo',
  FinanceAccountType.account => 'Cuentas',
  FinanceAccountType.card => 'Tarjetas',
};

String _accountShortTypeLabel(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => 'Efectivo',
  FinanceAccountType.account => 'Banco',
  FinanceAccountType.card => 'Tarjeta',
};

String _accountTypeSubtitle(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => 'Efectivo',
  FinanceAccountType.account => 'Cuenta bancaria',
  FinanceAccountType.card => 'Tarjeta de crédito',
};

IconData _accountIcon(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => Icons.payments_outlined,
  FinanceAccountType.account => Icons.account_balance_outlined,
  FinanceAccountType.card => Icons.credit_card_outlined,
};

Color _accountAccent(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => FinanceColors.chartTeal,
  FinanceAccountType.account => FinanceColors.income,
  FinanceAccountType.card => FinanceColors.expense,
};

Color _balanceColor(double balance) {
  if (balance < 0) return FinanceColors.expense;
  if (balance == 0) return FinanceColors.textSecondary;
  return FinanceColors.income;
}
