// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_category.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FinanceCategory _$FinanceCategoryFromJson(Map<String, dynamic> json) =>
    _FinanceCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      type: $enumDecode(_$FinanceCategoryTypeEnumMap, json['type']),
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$FinanceCategoryToJson(_FinanceCategory instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'type': _$FinanceCategoryTypeEnumMap[instance.type]!,
      'icon': instance.icon,
      'color': instance.color,
      'sortOrder': instance.sortOrder,
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$FinanceCategoryTypeEnumMap = {
  FinanceCategoryType.income: 'income',
  FinanceCategoryType.expense: 'expense',
};
