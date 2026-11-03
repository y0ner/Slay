import 'package:freezed_annotation/freezed_annotation.dart';

part 'finance_transaction.freezed.dart';
part 'finance_transaction.g.dart';

enum FinanceTransactionType {
  income,
  expense,
  transfer;

  static FinanceTransactionType fromWire(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in values) {
      if (type.name == normalized) return type;
    }
    return FinanceTransactionType.expense;
  }
}

@freezed
abstract class FinanceTransaction with _$FinanceTransaction {
  const FinanceTransaction._();

  const factory FinanceTransaction({
    required String id,
    required FinanceTransactionType type,
    required double amount,
    @Default(0.0) double fee,
    String? categoryId,
    required String accountId,
    String? toAccountId,
    required DateTime date,
    String? note,
    String? description,
    String? tag,
    String? imagePath,
    @Default(false) bool isFavorite,
    required DateTime updatedAt,
  }) = _FinanceTransaction;

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) =>
      _$FinanceTransactionFromJson(json);

  bool get isIncome => type == FinanceTransactionType.income;
  bool get isExpense => type == FinanceTransactionType.expense;
  bool get isTransfer => type == FinanceTransactionType.transfer;

  String get typeWire => type.name;
}
