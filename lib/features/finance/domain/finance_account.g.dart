// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FinanceAccount _$FinanceAccountFromJson(Map<String, dynamic> json) =>
    _FinanceAccount(
      id: json['id'] as String,
      name: json['name'] as String,
      type: $enumDecode(_$FinanceAccountTypeEnumMap, json['type']),
      initialBalance: (json['initialBalance'] as num?)?.toDouble() ?? 0.0,
      currentBalance: (json['currentBalance'] as num?)?.toDouble() ?? 0.0,
      isHidden: json['isHidden'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$FinanceAccountToJson(_FinanceAccount instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'type': _$FinanceAccountTypeEnumMap[instance.type]!,
      'initialBalance': instance.initialBalance,
      'currentBalance': instance.currentBalance,
      'isHidden': instance.isHidden,
      'sortOrder': instance.sortOrder,
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$FinanceAccountTypeEnumMap = {
  FinanceAccountType.cash: 'cash',
  FinanceAccountType.account: 'account',
  FinanceAccountType.card: 'card',
};
