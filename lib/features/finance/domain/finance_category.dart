import 'package:freezed_annotation/freezed_annotation.dart';

part 'finance_category.freezed.dart';
part 'finance_category.g.dart';

/// Tipo de categoría: solo existen ingresos y gastos.
enum FinanceCategoryType {
  income,
  expense;

  static FinanceCategoryType fromWire(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in values) {
      if (type.name == normalized) return type;
    }
    return FinanceCategoryType.expense;
  }
}

@freezed
abstract class FinanceCategory with _$FinanceCategory {
  const FinanceCategory._();

  const factory FinanceCategory({
    required String id,
    required String name,
    required FinanceCategoryType type,
    String? icon,
    String? color,
    @Default(0) int sortOrder,
    required DateTime updatedAt,
  }) = _FinanceCategory;

  factory FinanceCategory.fromJson(Map<String, dynamic> json) =>
      _$FinanceCategoryFromJson(json);

  bool get isIncome => type == FinanceCategoryType.income;

  String get typeWire => type.name;
}
