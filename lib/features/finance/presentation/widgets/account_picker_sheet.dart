import 'package:flutter/material.dart';

import '../../core/finance_formatters.dart';
import '../../domain/finance_account.dart';
import '../../theme/finance_theme.dart';

/// Selector de cuentas para el formulario de transacciones.
///
/// Se usa tanto para la cuenta principal como para el destino de una
/// transferencia. Devuelve `null` si el usuario cierra la hoja.
Future<FinanceAccount?> showAccountPickerSheet(
  BuildContext context, {
  required List<FinanceAccount> accounts,
  required String title,
  String? selectedId,
}) {
  return showModalBottomSheet<FinanceAccount>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.58,
      child: Material(
        color: FinanceColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
              child: Row(
                children: [
                  Text(title, style: FinanceTextStyles.sectionTitle),
                  const Spacer(),
                  IconButton(
                    key: const ValueKey('account_sheet_close'),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close, size: 19),
                    color: FinanceColors.textSecondary,
                    tooltip: 'Cerrar',
                  ),
                ],
              ),
            ),
            const Divider(height: 0.5, thickness: 0.5),
            Expanded(
              child: accounts.isEmpty
                  ? Center(
                      child: Text(
                        'No hay cuentas disponibles.',
                        style: FinanceTextStyles.body,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: accounts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final account = accounts[index];
                        return _AccountOption(
                          account: account,
                          selected: account.id == selectedId,
                          onTap: () => Navigator.of(sheetContext).pop(account),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AccountOption extends StatelessWidget {
  const _AccountOption({
    required this.account,
    required this.selected,
    required this.onTap,
  });

  final FinanceAccount account;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? FinanceColors.income.withValues(alpha: 0.12)
          : FinanceColors.cardSubtle,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('account_option_${account.id}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? FinanceColors.income : FinanceColors.divider,
              width: selected ? 1.2 : 0.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                _accountIcon(account.type),
                size: 20,
                color: FinanceColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FinanceTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _accountTypeLabel(account.type),
                      style: FinanceTextStyles.muted,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                FinanceFormatters.formatMoney(account.currentBalance),
                style: FinanceTextStyles.amount,
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_circle,
                  size: 16,
                  color: FinanceColors.income,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

IconData _accountIcon(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => Icons.payments_outlined,
  FinanceAccountType.account => Icons.account_balance_outlined,
  FinanceAccountType.card => Icons.credit_card_outlined,
};

String _accountTypeLabel(FinanceAccountType type) => switch (type) {
  FinanceAccountType.cash => 'Efectivo',
  FinanceAccountType.account => 'Cuenta',
  FinanceAccountType.card => 'Tarjeta',
};
