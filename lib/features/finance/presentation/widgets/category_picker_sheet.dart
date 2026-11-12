import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terminal_theme.dart';
import '../../domain/finance_category.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';
import '../screens/category_manager_screen.dart';

/// Bottom sheet de categorías del formulario de transacción.
///
/// Muestra las categorías del tipo que se está registrando (ingreso o gasto)
/// en una rejilla de 3 columnas, con soporte para entrar al gestor de categorías
/// con el botón del lápiz en la cabecera.
Future<FinanceCategory?> showCategoryPickerSheet(
  BuildContext context, {
  required List<FinanceCategory> categories,
  required FinanceCategoryType type,
  String? selectedId,
}) {
  return showModalBottomSheet<FinanceCategory>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Consumer(
      builder: (ctx, ref, _) {
        final liveCategories = ref
                .watch(financeCategoriesByTypeProvider(type))
                .valueOrNull ??
            categories.where((c) => c.type == type).toList(growable: false);

        return FractionallySizedBox(
          heightFactor: 0.76,
          child: Material(
            color: FinanceColors.card,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.zero),
              side: BorderSide(color: FinanceColors.divider, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      const Text(
                        'Categoría',
                        style: TextStyle(
                          fontFamily: TerminalTheme.pixelFamily,
                          fontSize: 16,
                          color: FinanceColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${liveCategories.length}',
                        style: const TextStyle(
                          fontFamily: TerminalTheme.monoFamily,
                          fontSize: 12,
                          color: FinanceColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        key: const ValueKey('category_sheet_edit'),
                        onPressed: () async {
                          await Navigator.of(context, rootNavigator: true).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => CategoryManagerScreen(type: type),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        color: FinanceColors.textSecondary,
                        tooltip: 'Gestionar categorías',
                      ),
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
                const Divider(height: 1, thickness: 1, color: FinanceColors.divider),
                Expanded(
                  child: liveCategories.isEmpty
                      ? const _EmptyCategories()
                      : GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.15,
                          ),
                          itemCount: liveCategories.length,
                          itemBuilder: (context, index) {
                            final category = liveCategories[index];
                            return _CategoryTile(
                              category: category,
                              selected: category.id == selectedId,
                              onTap: () =>
                                  Navigator.of(sheetContext).pop(category),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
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
    final displayName = category.icon != null && category.icon!.isNotEmpty
        ? '${category.name}\n${category.icon}'
        : category.name;

    return Material(
      color: selected
          ? accent.withValues(alpha: 0.16)
          : FinanceColors.cardSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(
          color: selected ? accent : FinanceColors.divider,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        key: ValueKey('category_option_${category.id}'),
        onTap: onTap,
        splashColor: accent.withValues(alpha: 0.2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Stack(
            children: [
              Center(
                child: Text(
                  displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: TerminalTheme.monoFamily,
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? accent : FinanceColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    color: accent,
                  ),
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
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.category_outlined,
              size: 32,
              color: FinanceColors.textMuted,
            ),
            SizedBox(height: 10),
            Text(
              'No hay categorías creadas aún.',
              style: TextStyle(
                fontFamily: TerminalTheme.monoFamily,
                fontSize: 13,
                color: FinanceColors.textSecondary,
              ),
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
  if (clean == null || clean.length != 6) return TerminalTheme.nightAccent;
  final parsed = int.tryParse(clean, radix: 16);
  if (parsed == null) return TerminalTheme.nightAccent;
  return Color(0xFF000000 | parsed);
}
