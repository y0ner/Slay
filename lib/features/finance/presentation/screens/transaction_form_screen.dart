import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/amount_expression.dart';
import '../../core/finance_formatters.dart';
import '../../data/repositories/finance_exceptions.dart';
import '../../data/repositories/finance_transaction_repository.dart';
import '../../domain/finance_account.dart';
import '../../domain/finance_category.dart';
import '../../domain/finance_transaction.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';
import '../widgets/account_picker_sheet.dart';
import '../widgets/category_picker_sheet.dart';
import '../widgets/custom_numeric_keypad.dart';

enum _KeypadTarget { amount, fee }

/// Formulario de alta de movimientos financieros.
///
/// Es el corazón operativo de la Capa 2: selector Ingreso/Gasto/
/// Transferencia, fecha, importe con teclado propio, categoría, cuentas,
/// nota/etiqueta/descripción y persistencia atómica en Drift a través de
/// [FinanceTransactionRepository]. Soporta tanto creación como edición.
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.initialTransaction,
    this.transactionId,
  });

  final FinanceTransaction? initialTransaction;
  final String? transactionId;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _noteController = TextEditingController();
  final _tagController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _editingTransactionId;
  bool get _isEditing => _editingTransactionId != null;

  FinanceTransactionType _type = FinanceTransactionType.expense;
  DateTime _date = DateTime.now();
  String _amount = '';
  String _fee = '';
  String? _categoryId;
  String? _accountId;
  String? _toAccountId;
  bool _keypadOpen = false;
  _KeypadTarget _keypadTarget = _KeypadTarget.amount;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _keypadOpen = widget.initialTransaction == null && widget.transactionId == null;
    HardwareKeyboard.instance.addHandler(_handleGlobalKey);
    if (widget.initialTransaction != null) {
      _initFromTransaction(widget.initialTransaction!);
    } else if (widget.transactionId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadTransactionById(widget.transactionId!);
      });
    }
  }

  void _initFromTransaction(FinanceTransaction tx) {
    _editingTransactionId = tx.id;
    _type = tx.type;
    _date = tx.date;
    _amount = _formatAmountValue(tx.amount);
    _fee = tx.fee > 0 ? _formatAmountValue(tx.fee) : '';
    _categoryId = tx.categoryId;
    _accountId = tx.accountId;
    _toAccountId = tx.toAccountId;
    _noteController.text = tx.note ?? '';
    _tagController.text = tx.tag ?? '';
    _descriptionController.text = tx.description ?? '';
  }

  static String _formatAmountValue(double val) {
    if (val == val.truncateToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2);
  }

  Future<void> _loadTransactionById(String id) async {
    final tx = await ref.read(financeTransactionRepositoryProvider).getById(id);
    if (tx != null && mounted) {
      setState(() {
        _initFromTransaction(tx);
      });
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalKey);
    _noteController.dispose();
    _tagController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  bool _handleGlobalKey(KeyEvent event) {
    if (!mounted) return false;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary.context?.widget is EditableText) {
      return false;
    }
    if (!_keypadOpen) {
      String? digit;
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
        digit = '0';
      } else if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
        digit = '1';
      } else if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
        digit = '2';
      } else if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
        digit = '3';
      } else if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
        digit = '4';
      } else if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
        digit = '5';
      } else if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
        digit = '6';
      } else if (key == LogicalKeyboardKey.digit7 || key == LogicalKeyboardKey.numpad7) {
        digit = '7';
      } else if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8) {
        digit = '8';
      } else if (key == LogicalKeyboardKey.digit9 || key == LogicalKeyboardKey.numpad9) {
        digit = '9';
      } else if (event.character != null && RegExp(r'^[0-9]$').hasMatch(event.character!)) {
        digit = event.character;
      }
      if (digit != null) {
        setState(() {
          _keypadTarget = _KeypadTarget.amount;
          _keypadOpen = true;
          _amount = digit!;
          _error = null;
        });
        return true;
      }
    }
    return false;
  }

  Color get _accentColor => switch (_type) {
    FinanceTransactionType.income => FinanceColors.income,
    FinanceTransactionType.expense => FinanceColors.expense,
    FinanceTransactionType.transfer => FinanceColors.balanceNeutral,
  };

  Color get _accentForeground => _type == FinanceTransactionType.transfer
      ? FinanceColors.background
      : Colors.white;

  String get _title {
    if (_isEditing) {
      return switch (_type) {
        FinanceTransactionType.income => 'Editar ingreso',
        FinanceTransactionType.expense => 'Editar gasto',
        FinanceTransactionType.transfer => 'Editar transferencia',
      };
    }
    return switch (_type) {
      FinanceTransactionType.income => 'Nuevo ingreso',
      FinanceTransactionType.expense => 'Nuevo gasto',
      FinanceTransactionType.transfer => 'Nueva transferencia',
    };
  }

  FinanceCategoryType get _requiredCategoryType =>
      _type == FinanceTransactionType.income
      ? FinanceCategoryType.income
      : FinanceCategoryType.expense;

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(financeVisibleAccountsProvider);
    final categoriesAsync = ref.watch(financeAllCategoriesProvider);
    final accounts = accountsAsync.valueOrNull ?? const <FinanceAccount>[];
    final categories = categoriesAsync.valueOrNull ?? const <FinanceCategory>[];

    final category = _resolveCategory(categories);
    final accountId = _resolveAccountId(accounts);
    final toAccountId = _resolveToAccountId(accounts, accountId);
    final fromAccount = _accountById(accounts, accountId);
    final toAccount = _accountById(accounts, toAccountId);
    final canPickCategory = categories.isNotEmpty;
    final canPickAccount = accounts.isNotEmpty;

    return Theme(
      data: FinanceTheme.dark,
      child: Scaffold(
        backgroundColor: FinanceColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _FormHeader(
                title: _title,
                onBack: _close,
                trailing: _isEditing
                    ? IconButton(
                        key: const ValueKey('finance_form_delete'),
                        onPressed: _saving ? null : _confirmDeleteCurrent,
                        icon: const Icon(Icons.delete_outline, size: 22),
                        color: FinanceColors.expense,
                        tooltip: 'Eliminar movimiento',
                      )
                    : null,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTypeSelector(),
                      const SizedBox(height: 16),
                      _FormFieldRow(
                        key: const ValueKey('finance_date_field'),
                        icon: Icons.calendar_today_outlined,
                        label: 'Fecha',
                        value: _formatDateTime(_date),
                        onTap: _pickDate,
                      ),
                      const SizedBox(height: 10),
                      _buildAmountCard(),
                      const SizedBox(height: 10),
                      if (_type != FinanceTransactionType.transfer) ...[
                        _FormFieldRow(
                          key: const ValueKey('finance_category_field'),
                          icon: Icons.sell_outlined,
                          label: 'Categoría',
                          value:
                              category?.name ??
                              (categoriesAsync.isLoading
                                  ? 'Cargando categorías…'
                                  : 'Seleccionar categoría'),
                          isPlaceholder: category == null,
                          onTap: canPickCategory ? _pickCategory : null,
                        ),
                        const SizedBox(height: 10),
                      ],
                      _buildAccountsSection(
                        accounts: accounts,
                        accountId: accountId,
                        toAccountId: toAccountId,
                        fromAccount: fromAccount,
                        toAccount: toAccount,
                        canPickAccount: canPickAccount,
                      ),
                      if (!accountsAsync.isLoading && accounts.isEmpty) ...[
                        const SizedBox(height: 8),
                        const _InlineNotice(
                          icon: Icons.info_outline,
                          message:
                              'No hay cuentas disponibles para registrar '
                              'el movimiento.',
                        ),
                      ],
                      const SizedBox(height: 16),
                      _LabeledTextField(
                        fieldKey: const ValueKey('finance_note_field'),
                        controller: _noteController,
                        label: 'Nota',
                        hint: 'Ej. Almuerzo con amigos',
                        maxLength: 120,
                        onTap: _dismissKeypad,
                      ),
                      const SizedBox(height: 12),
                      _LabeledTextField(
                        fieldKey: const ValueKey('finance_tag_field'),
                        controller: _tagController,
                        label: 'Etiqueta',
                        hint: 'Ej. regalo',
                        maxLength: 40,
                        onTap: _dismissKeypad,
                      ),
                      const SizedBox(height: 12),
                      _LabeledTextField(
                        fieldKey: const ValueKey('finance_description_field'),
                        controller: _descriptionController,
                        label: 'Descripción',
                        hint: 'Detalle opcional del movimiento',
                        maxLength: 500,
                        minLines: 2,
                        maxLines: 4,
                        onTap: _dismissKeypad,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        _ErrorBanner(message: _error!),
                      ],
                      const SizedBox(height: 16),
                      _buildActions(
                        accountId: accountId,
                        toAccountId: toAccountId,
                        category: category,
                      ),
                    ],
                  ),
                ),
              ),
              if (_keypadOpen)
                CustomNumericKeypad(
                  value: _keypadTarget == _KeypadTarget.amount ? _amount : _fee,
                  onChanged: _onKeypadChanged,
                  onDone: _finishKeypad,
                  onClose: () => setState(() => _keypadOpen = false),
                  accentColor: _accentColor,
                  targetLabel: _keypadTarget == _KeypadTarget.amount
                      ? 'Importe'
                      : 'Comisión',
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Row(
      children: [
        for (final type in FinanceTransactionType.values) ...[
          Expanded(
            child: _TypePill(
              key: ValueKey('finance_type_${type.name}'),
              label: _typeLabel(type),
              selected: _type == type,
              accent: _colorForType(type),
              onTap: () => _setType(type),
            ),
          ),
          if (type != FinanceTransactionType.values.last)
            const SizedBox(width: 8),
        ],
      ],
    );
  }

  Widget _buildAmountCard() {
    final display = _amount.isEmpty ? '0.00' : formatFinanceInput(_amount);
    final feeValue = _feeValue() ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: _keypadOpen && _keypadTarget == _KeypadTarget.amount
              ? _accentColor
              : FinanceColors.cardBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('IMPORTE', style: FinanceTextStyles.metricLabel),
              const Spacer(),
              const Text('COP', style: FinanceTextStyles.muted),
            ],
          ),
          const SizedBox(height: 6),
          InkWell(
            key: const ValueKey('finance_amount_field'),
            onTap: () => _openKeypad(_KeypadTarget.amount),
            borderRadius: BorderRadius.zero,
            child: Row(
              children: [
                Text(
                  r'$',
                  style: FinanceTextStyles.amountLarge.copyWith(
                    fontSize: 21,
                    color: _accentColor,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    display,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FinanceTextStyles.amountLarge.copyWith(
                      fontSize: 28,
                      color: _amount.isEmpty
                          ? FinanceColors.textSecondary
                          : FinanceColors.textPrimary,
                    ),
                  ),
                ),
                if (_keypadOpen && _keypadTarget == _KeypadTarget.amount)
                  Container(
                    width: 2,
                    height: 26,
                    color: _accentColor,
                    margin: const EdgeInsets.only(left: 2),
                  ),
              ],
            ),
          ),
          if (_type == FinanceTransactionType.transfer)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('finance_fee_field'),
                onPressed: () => _openKeypad(_KeypadTarget.fee),
                icon: const Icon(Icons.add_card_outlined, size: 15),
                label: Text(
                  feeValue == 0
                      ? 'Comisión'
                      : 'Comisión ${FinanceFormatters.formatMoney(feeValue)}',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: FinanceColors.textSecondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAccountsSection({
    required List<FinanceAccount> accounts,
    required String? accountId,
    required String? toAccountId,
    required FinanceAccount? fromAccount,
    required FinanceAccount? toAccount,
    required bool canPickAccount,
  }) {
    if (_type != FinanceTransactionType.transfer) {
      return _FormFieldRow(
        key: const ValueKey('finance_account_field'),
        icon: fromAccount == null
            ? Icons.account_balance_wallet_outlined
            : _accountIcon(fromAccount.type),
        label: 'Cuenta',
        value: fromAccount?.name ?? 'Seleccionar cuenta',
        isPlaceholder: fromAccount == null,
        onTap: canPickAccount
            ? () => _pickAccount(
                destination: false,
                accounts: accounts,
                selectedId: accountId,
              )
            : null,
      );
    }

    final destinationAccounts = accounts
        .where((account) => account.id != accountId)
        .toList(growable: false);

    return Column(
      children: [
        _FormFieldRow(
          key: const ValueKey('finance_from_account_field'),
          icon: fromAccount == null
              ? Icons.account_balance_wallet_outlined
              : _accountIcon(fromAccount.type),
          label: 'De',
          value: fromAccount?.name ?? 'Seleccionar cuenta',
          isPlaceholder: fromAccount == null,
          onTap: canPickAccount
              ? () => _pickAccount(
                  destination: false,
                  accounts: accounts,
                  selectedId: accountId,
                )
              : null,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const ValueKey('finance_swap_accounts'),
            onPressed: accountId != null && toAccountId != null
                ? () => _swapAccounts(accountId, toAccountId)
                : null,
            icon: const Icon(Icons.swap_vert, size: 17),
            label: const Text('Intercambiar'),
            style: TextButton.styleFrom(
              foregroundColor: FinanceColors.textSecondary,
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
        _FormFieldRow(
          key: const ValueKey('finance_to_account_field'),
          icon: toAccount == null
              ? Icons.account_balance_wallet_outlined
              : _accountIcon(toAccount.type),
          label: 'A',
          value: toAccount?.name ?? 'Seleccionar cuenta destino',
          isPlaceholder: toAccount == null,
          onTap: destinationAccounts.isNotEmpty
              ? () => _pickAccount(
                  destination: true,
                  accounts: destinationAccounts,
                  selectedId: toAccountId,
                )
              : null,
        ),
      ],
    );
  }

  Widget _buildActions({
    required String? accountId,
    required String? toAccountId,
    required FinanceCategory? category,
  }) {
    if (_isEditing) {
      return Row(
        children: [
          Expanded(
            child: FilledButton(
              key: const ValueKey('finance_save'),
              onPressed: _saving
                  ? null
                  : () => _submit(
                      closeAfter: true,
                      accountId: accountId,
                      toAccountId: toAccountId,
                      category: category,
                    ),
              style: FilledButton.styleFrom(
                backgroundColor: _accentColor,
                foregroundColor: _accentForeground,
                minimumSize: const Size.fromHeight(50),
              ),
              child: _saving
                  ? SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _accentForeground,
                      ),
                    )
                  : const Text('Actualizar'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              key: const ValueKey('finance_delete_btn'),
              onPressed: _saving ? null : _confirmDeleteCurrent,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: FinanceColors.expense, width: 1),
                foregroundColor: FinanceColors.expense,
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text('Eliminar'),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: FilledButton(
            key: const ValueKey('finance_save'),
            onPressed: _saving
                ? null
                : () => _submit(
                    closeAfter: true,
                    accountId: accountId,
                    toAccountId: toAccountId,
                    category: category,
                  ),
            style: FilledButton.styleFrom(
              backgroundColor: _accentColor,
              foregroundColor: _accentForeground,
              minimumSize: const Size.fromHeight(50),
            ),
            child: _saving
                ? SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _accentForeground,
                    ),
                  )
                : const Text('Guardar'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            key: const ValueKey('finance_continue'),
            onPressed: _saving
                ? null
                : () => _submit(
                    closeAfter: false,
                    accountId: accountId,
                    toAccountId: toAccountId,
                    category: category,
                  ),
            style: FilledButton.styleFrom(
              backgroundColor: FinanceColors.buttonSecondary,
              foregroundColor: FinanceColors.textPrimary,
              minimumSize: const Size.fromHeight(50),
            ),
            child: const Text('Continuar'),
          ),
        ),
      ],
    );
  }

  FinanceCategory? _resolveCategory(List<FinanceCategory> categories) {
    if (_type == FinanceTransactionType.transfer) return null;
    for (final category in categories) {
      if (category.id == _categoryId &&
          category.type == _requiredCategoryType) {
        return category;
      }
    }
    return null;
  }

  String? _resolveAccountId(List<FinanceAccount> accounts) {
    if (accounts.isEmpty) return null;
    final selected = _accountId;
    if (selected != null && accounts.any((account) => account.id == selected)) {
      return selected;
    }
    return accounts.first.id;
  }

  String? _resolveToAccountId(
    List<FinanceAccount> accounts,
    String? accountId,
  ) {
    if (_type != FinanceTransactionType.transfer ||
        accountId == null ||
        accounts.length < 2) {
      return null;
    }
    final selected = _toAccountId;
    if (selected != null &&
        selected != accountId &&
        accounts.any((account) => account.id == selected)) {
      return selected;
    }
    for (final account in accounts) {
      if (account.id != accountId) return account.id;
    }
    return null;
  }

  FinanceAccount? _accountById(
    List<FinanceAccount> accounts,
    String? accountId,
  ) {
    if (accountId == null) return null;
    for (final account in accounts) {
      if (account.id == accountId) return account;
    }
    return null;
  }

  void _setType(FinanceTransactionType type) {
    if (_type == type) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _type = type;
      _categoryId = null;
      _fee = '';
      _toAccountId = null;
      _keypadOpen = false;
      _keypadTarget = _KeypadTarget.amount;
      _error = null;
    });
  }

  void _swapAccounts(String accountId, String toAccountId) {
    setState(() {
      _accountId = toAccountId;
      _toAccountId = accountId;
      _error = null;
    });
  }

  Future<void> _pickCategory() async {
    final categories = ref.read(financeAllCategoriesProvider).valueOrNull;
    if (categories == null || categories.isEmpty) return;
    final category = await showCategoryPickerSheet(
      context,
      categories: categories,
      type: _requiredCategoryType,
      selectedId: _categoryId,
    );
    if (category == null || !mounted) return;
    setState(() {
      _categoryId = category.id;
      _error = null;
    });
    _dismissKeypad();
  }

  Future<void> _pickAccount({
    required bool destination,
    required List<FinanceAccount> accounts,
    required String? selectedId,
  }) async {
    if (accounts.isEmpty) return;
    final account = await showAccountPickerSheet(
      context,
      accounts: accounts,
      title: destination ? 'Cuenta destino' : 'Cuenta',
      selectedId: selectedId,
    );
    if (account == null || !mounted) return;
    setState(() {
      if (destination) {
        _toAccountId = account.id;
      } else {
        _accountId = account.id;
      }
      _error = null;
    });
    _dismissKeypad();
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Fecha del movimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      builder: (context, child) => Theme(
        data: FinanceTheme.dark,
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
      _error = null;
    });
  }

  void _openKeypad(_KeypadTarget target) {
    FocusScope.of(context).unfocus();
    setState(() {
      _keypadTarget = target;
      _keypadOpen = true;
      _error = null;
    });
  }

  void _dismissKeypad() {
    if (!_keypadOpen) return;
    setState(() => _keypadOpen = false);
  }

  void _onKeypadChanged(String value) {
    setState(() {
      if (_keypadTarget == _KeypadTarget.amount) {
        _amount = value;
      } else {
        _fee = value;
      }
      _error = null;
    });
  }

  void _finishKeypad() {
    final raw = _keypadTarget == _KeypadTarget.amount ? _amount : _fee;
    final value = evaluateFinanceExpression(raw);

    if (_keypadTarget == _KeypadTarget.amount) {
      if (value == null || value <= 0) {
        setState(() => _error = 'Escribe un importe mayor que cero.');
        return;
      }
      setState(() {
        _amount = _plain(value);
        _keypadOpen = false;
        _error = null;
      });
      return;
    }

    if (_fee.trim().isEmpty) {
      setState(() {
        _fee = '';
        _keypadOpen = false;
        _error = null;
      });
      return;
    }
    if (value == null || value < 0) {
      setState(() => _error = 'La comisión no es válida.');
      return;
    }
    setState(() {
      _fee = value == 0 ? '' : _plain(value);
      _keypadOpen = false;
      _error = null;
    });
  }

  Future<void> _submit({
    required bool closeAfter,
    required String? accountId,
    required String? toAccountId,
    required FinanceCategory? category,
  }) async {
    if (_saving) return;

    final validationError = _validate(
      accountId: accountId,
      toAccountId: toAccountId,
      category: category,
    );
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    final amount = evaluateFinanceExpression(_amount)!;
    final fee = _type == FinanceTransactionType.transfer
        ? (_feeValue() ?? 0)
        : 0.0;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_isEditing) {
        await ref
            .read(financeTransactionRepositoryProvider)
            .updateTransaction(
              id: _editingTransactionId!,
              type: _type,
              amount: amount,
              fee: fee,
              accountId: accountId!,
              toAccountId: _type == FinanceTransactionType.transfer
                  ? toAccountId
                  : null,
              categoryId: _type == FinanceTransactionType.transfer
                  ? null
                  : category?.id,
              date: _date,
              note: _nullIfEmpty(_noteController.text),
              description: _nullIfEmpty(_descriptionController.text),
              tag: _nullIfEmpty(_tagController.text),
            );

        if (!mounted) return;
        _close();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movimiento actualizado')),
        );
        return;
      }

      await ref
          .read(financeTransactionRepositoryProvider)
          .createTransaction(
            type: _type,
            amount: amount,
            fee: fee,
            accountId: accountId!,
            toAccountId: _type == FinanceTransactionType.transfer
                ? toAccountId
                : null,
            categoryId: _type == FinanceTransactionType.transfer
                ? null
                : category?.id,
            date: _date,
            note: _nullIfEmpty(_noteController.text),
            description: _nullIfEmpty(_descriptionController.text),
            tag: _nullIfEmpty(_tagController.text),
          );

      if (!mounted) return;

      if (closeAfter) {
        _close();
        return;
      }

      setState(() {
        _amount = '';
        _fee = '';
        _noteController.clear();
        _keypadOpen = false;
        _keypadTarget = _KeypadTarget.amount;
        _saving = false;
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Guardado. Importe y nota listos para el siguiente.'),
        ),
      );
    } on FinanceValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar el movimiento. Intenta de nuevo.';
      });
    }
  }

  Future<void> _confirmDeleteCurrent() async {
    if (!_isEditing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: FinanceColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: FinanceColors.cardBorder, width: 1),
        ),
        title: const Text(
          'Eliminar movimiento',
          style: FinanceTextStyles.sectionTitle,
        ),
        content: const Text(
          '¿Estás seguro de que deseas eliminar este movimiento? Se recalcularán los saldos de tus cuentas.',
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

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(financeTransactionRepositoryProvider)
          .deleteTransaction(_editingTransactionId!);
      if (!mounted) return;
      _close();
      messenger.showSnackBar(
        const SnackBar(content: Text('Movimiento eliminado')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Error al eliminar el movimiento: $e';
      });
    }
  }

  String? _validate({
    required String? accountId,
    required String? toAccountId,
    required FinanceCategory? category,
  }) {
    final amount = evaluateFinanceExpression(_amount);
    if (amount == null || amount <= 0) {
      return 'Escribe un importe mayor que cero.';
    }
    if (accountId == null) {
      return 'Selecciona una cuenta.';
    }

    if (_type == FinanceTransactionType.transfer) {
      if (toAccountId == null) return 'Selecciona la cuenta destino.';
      if (toAccountId == accountId) {
        return 'Las cuentas de origen y destino deben ser diferentes.';
      }
      final fee = _feeValue();
      if (fee == null || fee < 0) return 'La comisión no es válida.';
    } else if (category == null) {
      return 'Selecciona una categoría.';
    }

    return null;
  }

  double? _feeValue() {
    if (_fee.trim().isEmpty) return 0;
    return evaluateFinanceExpression(_fee);
  }

  void _close() {
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    context.go('/finance/transactions');
  }

  static String _plain(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  static String? _nullIfEmpty(String value) {
    final cleaned = value.trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}

class _FormHeader extends StatelessWidget {
  const _FormHeader({
    required this.title,
    required this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
      decoration: const BoxDecoration(
        color: FinanceColors.background,
        border: Border(
          bottom: BorderSide(color: FinanceColors.cardBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('finance_form_back'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new, size: 17),
            color: FinanceColors.textSecondary,
            tooltip: 'Volver',
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: FinanceTextStyles.screenTitle),
                const Text('COP · Peso colombiano', style: FinanceTextStyles.muted),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    super.key,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.13)
          : FinanceColors.cardSubtle,
      borderRadius: BorderRadius.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.zero,
            border: Border.all(
              color: selected ? accent : FinanceColors.cardBorder,
              width: 1,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: FinanceTheme.monoFamily,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? accent : FinanceColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FormFieldRow extends StatelessWidget {
  const _FormFieldRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    this.isPlaceholder = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FinanceColors.cardSubtle,
      borderRadius: BorderRadius.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.zero,
            border: Border.all(color: FinanceColors.cardBorder, width: 1),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: FinanceColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: FinanceTextStyles.metricLabel,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FinanceTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isPlaceholder
                            ? FinanceColors.textSecondary
                            : FinanceColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.chevron_right,
                  size: 19,
                  color: FinanceColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledTextField extends StatelessWidget {
  const _LabeledTextField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.hint,
    required this.maxLength,
    required this.onTap,
    this.minLines = 1,
    this.maxLines = 1,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final String hint;
  final int maxLength;
  final int minLines;
  final int maxLines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: FinanceTextStyles.metricLabel),
        const SizedBox(height: 6),
        TextField(
          key: fieldKey,
          controller: controller,
          onTap: onTap,
          maxLength: maxLength,
          minLines: minLines,
          maxLines: maxLines,
          textCapitalization: TextCapitalization.sentences,
          style: FinanceTextStyles.body,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            isDense: true,
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: FinanceColors.expense.withValues(alpha: 0.12),
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: FinanceColors.expense.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            size: 17,
            color: FinanceColors.expense,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: FinanceTextStyles.caption.copyWith(
                color: FinanceColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: FinanceColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(child: Text(message, style: FinanceTextStyles.caption)),
      ],
    );
  }
}

String _typeLabel(FinanceTransactionType type) => switch (type) {
  FinanceTransactionType.income => 'Ingreso',
  FinanceTransactionType.expense => 'Gasto',
  FinanceTransactionType.transfer => 'Transferencia',
};

Color _colorForType(FinanceTransactionType type) => switch (type) {
  FinanceTransactionType.income => FinanceColors.income,
  FinanceTransactionType.expense => FinanceColors.expense,
  FinanceTransactionType.transfer => FinanceColors.balanceNeutral,
};

IconData _accountIcon(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => Icons.payments_outlined,
  FinanceAccountType.account => Icons.account_balance_outlined,
  FinanceAccountType.card => Icons.credit_card_outlined,
};

String _formatDateTime(DateTime date) {
  const weekdays = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
  final hour = date.hour == 0
      ? 12
      : (date.hour > 12 ? date.hour - 12 : date.hour);
  final period = date.hour < 12 ? 'a.m.' : 'p.m.';
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.day}/${date.month}/${date.year} '
      '(${weekdays[date.weekday - 1]}) $hour:$minute $period';
}
