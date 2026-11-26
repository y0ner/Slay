import '../domain/finance_category.dart';

/// Paleta oficial de badges/gráficas del módulo (sección 3 de la guía).
const List<String> financeCategoryPalette = [
  '#FA5252', // coral
  '#FB923C', // orange
  '#FACC15', // yellow
  '#EAB308', // bright yellow
  '#84CC16', // lime
  '#14B8A6', // teal
  '#A855F7', // purple
  '#06B6D4', // cyan
];

/// Categoría sembrada al crear la base por primera vez.
///
/// Los ids son UUID v4 fijos (no aleatorios) para que la siembra sea
/// idempotente: correrla dos veces no duplica filas.
class FinanceSeedCategory {
  const FinanceSeedCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final FinanceCategoryType type;
  final String? icon;
  final String color;
  final int sortOrder;
}

const List<FinanceSeedCategory> financeSeedCategories = [
  // ── Ingresos ─────────────────────────────────────────────
  FinanceSeedCategory(
    id: 'a1000000-0000-4000-8000-000000000001',
    name: 'Salario 💼',
    type: FinanceCategoryType.income,
    icon: '💼',
    color: '#FA5252',
    sortOrder: 0,
  ),
  FinanceSeedCategory(
    id: 'a1000000-0000-4000-8000-000000000002',
    name: 'Ventas 🛒',
    type: FinanceCategoryType.income,
    icon: '🛒',
    color: '#FB923C',
    sortOrder: 1,
  ),
  FinanceSeedCategory(
    id: 'a1000000-0000-4000-8000-000000000003',
    name: 'Freelance 💻',
    type: FinanceCategoryType.income,
    icon: '💻',
    color: '#FACC15',
    sortOrder: 2,
  ),
  FinanceSeedCategory(
    id: 'a1000000-0000-4000-8000-000000000004',
    name: 'Regalos 🎁',
    type: FinanceCategoryType.income,
    icon: '🎁',
    color: '#EAB308',
    sortOrder: 3,
  ),
  FinanceSeedCategory(
    id: 'a1000000-0000-4000-8000-000000000005',
    name: 'Reembolsos ↩️',
    type: FinanceCategoryType.income,
    icon: '↩️',
    color: '#84CC16',
    sortOrder: 4,
  ),
  FinanceSeedCategory(
    id: 'a1000000-0000-4000-8000-000000000006',
    name: 'Otros ingresos 💵',
    type: FinanceCategoryType.income,
    icon: '💵',
    color: '#14B8A6',
    sortOrder: 5,
  ),

  // ── Gastos ───────────────────────────────────────────────
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000001',
    name: 'Comida 🍔',
    type: FinanceCategoryType.expense,
    icon: '🍔',
    color: '#FA5252',
    sortOrder: 0,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000002',
    name: 'Transporte 🚌',
    type: FinanceCategoryType.expense,
    icon: '🚌',
    color: '#FB923C',
    sortOrder: 1,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000003',
    name: 'Hogar 🏠',
    type: FinanceCategoryType.expense,
    icon: '🏠',
    color: '#FACC15',
    sortOrder: 2,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000004',
    name: 'Servicios 💡',
    type: FinanceCategoryType.expense,
    icon: '💡',
    color: '#EAB308',
    sortOrder: 3,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000005',
    name: 'Salud 💊',
    type: FinanceCategoryType.expense,
    icon: '💊',
    color: '#84CC16',
    sortOrder: 4,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000006',
    name: 'Educación 📚',
    type: FinanceCategoryType.expense,
    icon: '📚',
    color: '#14B8A6',
    sortOrder: 5,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000007',
    name: 'Ropa 👕',
    type: FinanceCategoryType.expense,
    icon: '👕',
    color: '#A855F7',
    sortOrder: 6,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000008',
    name: 'Entretenimiento 🎮',
    type: FinanceCategoryType.expense,
    icon: '🎮',
    color: '#06B6D4',
    sortOrder: 7,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000009',
    name: 'Cuidado personal 💈',
    type: FinanceCategoryType.expense,
    icon: '💈',
    color: '#FA5252',
    sortOrder: 8,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000010',
    name: 'Mascotas 🐾',
    type: FinanceCategoryType.expense,
    icon: '🐾',
    color: '#FB923C',
    sortOrder: 9,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000011',
    name: 'Regalos 🎁',
    type: FinanceCategoryType.expense,
    icon: '🎁',
    color: '#FACC15',
    sortOrder: 10,
  ),
  FinanceSeedCategory(
    id: 'b2000000-0000-4000-8000-000000000012',
    name: 'Otros gastos 📦',
    type: FinanceCategoryType.expense,
    icon: '📦',
    color: '#EAB308',
    sortOrder: 11,
  ),
];
