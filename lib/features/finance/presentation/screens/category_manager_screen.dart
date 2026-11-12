import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terminal_theme.dart';
import '../../data/repositories/finance_category_repository.dart';
import '../../data/repositories/finance_exceptions.dart';
import '../../domain/finance_category.dart';
import '../../theme/finance_theme.dart';
import '../finance_providers.dart';

/// Pantalla de gestión de categorías (alta, edición, borrado y reordenamiento).
///
/// Refleja la vista oficial de "Categoría de gastos / ingresos" de las capturas:
/// - Cabecera con título dinámico, botón atrás y botón '+' para crear.
/// - Lista reordenable con botón rojo '-' para borrar, nombre con emoji,
///   lápiz para editar y manija de arrastre.
class CategoryManagerScreen extends ConsumerStatefulWidget {
  const CategoryManagerScreen({super.key, required this.type});

  final FinanceCategoryType type;

  @override
  ConsumerState<CategoryManagerScreen> createState() =>
      _CategoryManagerScreenState();
}

class _CategoryManagerScreenState extends ConsumerState<CategoryManagerScreen> {
  bool _subcategoriesEnabled = false;

  String get _title => widget.type == FinanceCategoryType.expense
      ? 'Categoría de gastos'
      : 'Categoría de ingresos';

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(
      financeCategoriesByTypeProvider(widget.type),
    );

    return Scaffold(
      backgroundColor: FinanceColors.background,
      appBar: AppBar(
        backgroundColor: FinanceColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: FinanceColors.textPrimary,
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Volver',
        ),
        title: Text(
          _title,
          style: const TextStyle(
            fontFamily: TerminalTheme.pixelFamily,
            fontSize: 18,
            color: FinanceColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('category_manager_add'),
            icon: const Icon(Icons.add, size: 24),
            color: FinanceColors.textPrimary,
            onPressed: () => _openCategoryDialog(),
            tooltip: 'Añadir categoría',
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: FinanceColors.divider,
          ),
        ),
      ),
      body: SafeArea(
        child: categoriesAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Error al cargar categorías: $err',
                style: const TextStyle(
                  fontFamily: TerminalTheme.monoFamily,
                  color: FinanceColors.expense,
                ),
              ),
            ),
          ),
          data: (categories) {
            return Column(
              children: [
                _buildSubcategoriesToggle(),
                const Divider(height: 1, thickness: 1, color: FinanceColors.divider),
                Expanded(
                  child: categories.isEmpty
                      ? const Center(
                          child: Text(
                            'No hay categorías.',
                            style: TextStyle(
                              fontFamily: TerminalTheme.monoFamily,
                              color: FinanceColors.textSecondary,
                            ),
                          ),
                        )
                      : ReorderableListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: categories.length,
                          onReorder: (oldIndex, newIndex) =>
                              _onReorder(categories, oldIndex, newIndex),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            return _CategoryManageTile(
                              key: ValueKey(cat.id),
                              category: cat,
                              onDelete: () => _confirmDelete(cat),
                              onEdit: () => _openCategoryDialog(category: cat),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSubcategoriesToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: FinanceColors.card,
      child: Row(
        children: [
          const Text(
            'Subcategorías',
            style: TextStyle(
              fontFamily: TerminalTheme.monoFamily,
              fontSize: 14,
              color: FinanceColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Switch(
            value: _subcategoriesEnabled,
            onChanged: (val) {
              setState(() => _subcategoriesEnabled = val);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _onReorder(
    List<FinanceCategory> list,
    int oldIndex,
    int newIndex,
  ) async {
    HapticFeedback.selectionClick();
    final items = List<FinanceCategory>.from(list);
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = items.removeAt(oldIndex);
    items.insert(newIndex, item);
    final orderedIds = items.map((e) => e.id).toList(growable: false);

    await ref
        .read(financeCategoryRepositoryProvider)
        .reorderCategories(orderedIds);
  }

  Future<void> _confirmDelete(FinanceCategory category) async {
    HapticFeedback.selectionClick();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: FinanceColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: FinanceColors.divider, width: 1),
        ),
        title: const Text(
          'Eliminar categoría',
          style: TextStyle(
            fontFamily: TerminalTheme.pixelFamily,
            color: FinanceColors.textPrimary,
          ),
        ),
        content: Text(
          '¿Deseas eliminar la categoría "${category.name}"?',
          style: const TextStyle(
            fontFamily: TerminalTheme.monoFamily,
            color: FinanceColors.textPrimary,
          ),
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

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(financeCategoryRepositoryProvider)
          .deleteCategory(category.id);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Categoría "${category.name}" eliminada'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on FinanceEntityInUseException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: FinanceColors.expense,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error al eliminar: $e'),
          backgroundColor: FinanceColors.expense,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openCategoryDialog({FinanceCategory? category}) async {
    final isEditing = category != null;
    final nameCtrl = TextEditingController(text: category?.name ?? '');
    final iconCtrl = TextEditingController(text: category?.icon ?? '');

    final quickEmojis = widget.type == FinanceCategoryType.expense
        ? ['🚗', '🏠', '⛽', '👤', '🏍️', '🍟', '🍳', '🍛', '🍝', '✏️', '💈', '🍎']
        : ['💵', '🎮', '💲', '🎁', '💼', '📈', '🤝', '🏦'];

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: FinanceColors.card,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: FinanceColors.divider, width: 1),
          ),
          title: Text(
            isEditing ? 'Editar categoría' : 'Nueva categoría',
            style: const TextStyle(
              fontFamily: TerminalTheme.pixelFamily,
              color: FinanceColors.textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const ValueKey('category_dialog_name'),
                  controller: nameCtrl,
                  autofocus: true,
                  style: const TextStyle(
                    fontFamily: TerminalTheme.monoFamily,
                    color: FinanceColors.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la categoría',
                    hintText: 'Ej. Gimnasio',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: FinanceColors.divider),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('category_dialog_icon'),
                  controller: iconCtrl,
                  style: const TextStyle(fontSize: 18),
                  decoration: const InputDecoration(
                    labelText: 'Emoji / Ícono',
                    hintText: 'Ej. 🏋️',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: FinanceColors.divider),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Sugerencias rápidas:',
                  style: TextStyle(
                    fontFamily: TerminalTheme.monoFamily,
                    fontSize: 11,
                    color: FinanceColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final emoji in quickEmojis)
                      InkWell(
                        onTap: () {
                          setDialogState(() {
                            iconCtrl.text = emoji;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: FinanceColors.cardSubtle,
                            border: Border.all(
                              color: iconCtrl.text == emoji
                                  ? TerminalTheme.nightAccent
                                  : FinanceColors.divider,
                              width: 1,
                            ),
                          ),
                          child: Text(emoji, style: const TextStyle(fontSize: 16)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              key: const ValueKey('category_dialog_save'),
              style: FilledButton.styleFrom(
                backgroundColor: TerminalTheme.nightAccent,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: Text(isEditing ? 'Actualizar' : 'Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result != true || !mounted) return;

    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;
    final icon = iconCtrl.text.trim();

    try {
      final repo = ref.read(financeCategoryRepositoryProvider);
      if (isEditing) {
        await repo.updateCategory(
          id: category.id,
          name: name,
          icon: icon.isEmpty ? null : icon,
          color: category.color,
        );
      } else {
        await repo.createCategory(
          name: name,
          type: widget.type,
          icon: icon.isEmpty ? null : icon,
        );
      }
    } catch (e) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: FinanceColors.expense,
        ),
      );
    }
  }
}

class _CategoryManageTile extends StatelessWidget {
  const _CategoryManageTile({
    super.key,
    required this.category,
    required this.onDelete,
    required this.onEdit,
  });

  final FinanceCategory category;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final displayName = category.icon != null && category.icon!.isNotEmpty
        ? '${category.name} ${category.icon}'
        : category.name;

    return Container(
      decoration: const BoxDecoration(
        color: FinanceColors.card,
        border: Border(
          bottom: BorderSide(color: FinanceColors.divider, width: 0.5),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: IconButton(
          icon: const Icon(
            Icons.remove_circle,
            color: FinanceColors.expense,
            size: 22,
          ),
          onPressed: onDelete,
          tooltip: 'Eliminar categoría',
        ),
        title: Text(
          displayName,
          style: const TextStyle(
            fontFamily: TerminalTheme.monoFamily,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: FinanceColors.textPrimary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              color: FinanceColors.textSecondary,
              onPressed: onEdit,
              tooltip: 'Editar categoría',
            ),
            const Icon(
              Icons.menu,
              size: 20,
              color: FinanceColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
