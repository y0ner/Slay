import 'package:flutter/material.dart';

import '../../domain/finance_category.dart';
import '../../theme/finance_theme.dart';

/// Bottom sheet de categorías del formulario de transacción.
///
/// Muestra solo las categorías del tipo que se está registrando (ingreso
/// o gasto) en una rejilla de 3 columnas, tal como en los screenshots.
Future<FinanceCategory?> showCategoryPickerSheet(
  BuildContext context, {
  required List<FinanceCategory> categories,
  required FinanceCategoryType type,
  String? selectedId,
}) {
  final filtered = categories
      .where((category) => category.type == type)
      .toList(growable: false);

  return showModalBottomSheet<FinanceCategory>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.74,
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
                  const Text(
                    'Categoría',
                    style: FinanceTextStyles.sectionTitle,
                  ),
                  const SizedBox(width: 8),
                  Text('${filtered.length}', style: FinanceTextStyles.caption),
                  const Spacer(),
                  IconButton(
                    key: const ValueKey('category_sheet_close'),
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
              child: filtered.isEmpty
                  ? const _EmptyCategories()
                  : GridView.builder(
                      padding: const EdgeInsets.all(14),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1,
                          ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final category = filtered[index];
                        return _CategoryTile(
                          category: category,
                          selected: category.id == selectedId,
                          onTap: () => Navigator.of(sheetContext).pop(category),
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

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final FinanceCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _parseColor(category.color);

    return Material(
      color: selected
          ? accent.withValues(alpha: 0.18)
          : FinanceColors.cardSubtle,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('category_option_${category.id}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accent : FinanceColors.divider,
              width: selected ? 1.2 : 0.5,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Text(
                  category.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: FinanceColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(Icons.check_circle, size: 14, color: accent),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCategories extends StatelessWidget {
  const _EmptyCategories();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.category_outlined,
              size: 34,
              color: FinanceColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              'No hay categorías de este tipo todavía.',
              style: FinanceTextStyles.body,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

Color _parseColor(String? hex) {
  final clean = hex?.replaceFirst('#', '');
  if (clean == null || clean.length != 6) return FinanceColors.chartTeal;
  final parsed = int.tryParse(clean, radix: 16);
  if (parsed == null) return FinanceColors.chartTeal;
  return Color(0xFF000000 | parsed);
}
