import 'package:flutter/material.dart';

import '../../core/finance_formatters.dart';
import '../../theme/finance_theme.dart';

/// Una métrica monetaria del banner de resumen.
class FinanceMetric {
  const FinanceMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

/// Banner de tres columnas (Ingresos/Gastos/Balance o Capital/A deber/
/// Balance) usado por las vistas de Finanzas.
class FinanceMetricsBanner extends StatelessWidget {
  const FinanceMetricsBanner({super.key, required this.metrics});

  final List<FinanceMetric> metrics;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: FinanceColors.cardSubtle,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: FinanceColors.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < metrics.length; i++) ...[
            Expanded(child: _Metric(metric: metrics[i])),
            if (i < metrics.length - 1)
              Container(width: 0.5, height: 34, color: FinanceColors.divider),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.metric});

  final FinanceMetric metric;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          metric.label,
          textAlign: TextAlign.center,
          style: FinanceTextStyles.metricLabel,
        ),
        const SizedBox(height: 5),
        // Aire lateral: con millones, los tres montos quedaban pegados.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              FinanceFormatters.formatMoney(metric.value),
              maxLines: 1,
              style: FinanceTextStyles.amount.copyWith(
                color: metric.color,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
