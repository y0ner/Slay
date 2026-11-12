// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_transaction.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FinanceTransaction _$FinanceTransactionFromJson(Map<String, dynamic> json) =>
    _FinanceTransaction(
      id: json['id'] as String,
      type: $enumDecode(_$FinanceTransactionTypeEnumMap, json['type']),
      amount: (json['amount'] as num).toDouble(),
      fee: (json['fee'] as num?)?.toDouble() ?? 0.0,
      categoryId: json['categoryId'] as String?,
      accountId: json['accountId'] as String,
      toAccountId: json['toAccountId'] as String?,
      date: DateTime.parse(json['date'] as String),
      note: json['note'] as String?,
      description: json['description'] as String?,
      tag: json['tag'] as String?,
      imagePath: json['imagePath'] as String?,
      isFavorite: json['isFavorite'] as bool? ?? false,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$FinanceTransactionToJson(_FinanceTransaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': _$FinanceTransactionTypeEnumMap[instance.type]!,
      'amount': instance.amount,
      'fee': instance.fee,
      'categoryId': instance.categoryId,
      'accountId': instance.accountId,
      'toAccountId': instance.toAccountId,
      'date': instance.date.toIso8601String(),
      'note': instance.note,
      'description': instance.description,
      'tag': instance.tag,
      'imagePath': instance.imagePath,
      'isFavorite': instance.isFavorite,
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$FinanceTransactionTypeEnumMap = {
  FinanceTransactionType.income: 'income',
  FinanceTransactionType.expense: 'expense',
  FinanceTransactionType.transfer: 'transfer',
};
