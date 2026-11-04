import 'package:flutter/material.dart';

import '../../theme/finance_theme.dart';

/// Estado vacío/error de una sección de Finanzas.
///
/// No es un "próximamente": se muestra únicamente cuando la base local
/// no tiene datos (o falló la consulta), y desaparece en cuanto hay
/// movimientos o cuentas.
class FinanceEmptyState extends StatelessWidget {
  const FinanceEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FinanceColors.divider, width: 0.5),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: FinanceColors.textMuted),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: FinanceTextStyles.sectionTitle,
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: FinanceTextStyles.caption,
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}
