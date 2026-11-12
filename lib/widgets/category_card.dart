import 'package:flutter/material.dart';
import '../core/theme/terminal_theme.dart';
import '../data/models/category.dart';

/// Tarjeta de categoría estilo terminal: panel con borde 1px, marcador
/// cuadrado del color de la categoría y tipografía monoespaciada estructurada.
class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.category,
    this.onTap,
    this.onLongPress,
  });

  final Category category;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  Color _parseColor(String h) {
    final v = int.parse(h.replaceFirst('#', '0xFF'));
    return Color(v);
  }

  @override
  Widget build(BuildContext context) {
    final color = _parseColor(category.color);
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    return Material(
      color: colors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: colors.line),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: spacing.insetsLg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Marcador cuadrado del color de la categoría.
              Container(
                width: 14,
                height: 14,
                color: color,
              ),
              spacing.vGapMd,
              Text(
                category.name,
                style: textTheme.titleMedium?.copyWith(
                  color: colors.fg,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              spacing.vGapXs,
              Text(
                '${category.taskCount} tareas',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
