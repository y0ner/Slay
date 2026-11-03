import 'package:freezed_annotation/freezed_annotation.dart';

part 'finance_account.freezed.dart';
part 'finance_account.g.dart';

/// Tipo de cuenta. El módulo solo maneja COP, así que no hay moneda por
/// cuenta: el tipo describe el origen del dinero, no la divisa.
enum FinanceAccountType {
  cash,
  account,
  card;

  /// Convierte el valor persistido en Drift/Supabase. Ante un valor
  /// desconocido cae en `account` para no romper la UI con datos viejos.
  static FinanceAccountType fromWire(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in values) {
      if (type.name == normalized) return type;
    }
    return FinanceAccountType.account;
  }
}

@freezed
abstract class FinanceAccount with _$FinanceAccount {
  const FinanceAccount._();

  const factory FinanceAccount({
    required String id,
    required String name,
    required FinanceAccountType type,
    @Default(0.0) double initialBalance,
    @Default(0.0) double currentBalance,
    @Default(false) bool isHidden,
    @Default(0) int sortOrder,
    required DateTime updatedAt,
  }) = _FinanceAccount;

  factory FinanceAccount.fromJson(Map<String, dynamic> json) =>
      _$FinanceAccountFromJson(json);

  bool get isCash => type == FinanceAccountType.cash;
  bool get isCard => type == FinanceAccountType.card;

  String get typeWire => type.name;
}
