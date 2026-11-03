// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'finance_transaction.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FinanceTransaction {

 String get id; FinanceTransactionType get type; double get amount; double get fee; String? get categoryId; String get accountId; String? get toAccountId; DateTime get date; String? get note; String? get description; String? get tag; String? get imagePath; bool get isFavorite; DateTime get updatedAt;
/// Create a copy of FinanceTransaction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FinanceTransactionCopyWith<FinanceTransaction> get copyWith => _$FinanceTransactionCopyWithImpl<FinanceTransaction>(this as FinanceTransaction, _$identity);

  /// Serializes this FinanceTransaction to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FinanceTransaction;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FinanceTransaction&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.fee, _this.fee) || other.fee == _this.fee)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.toAccountId, _this.toAccountId) || other.toAccountId == _this.toAccountId)&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.tag, _this.tag) || other.tag == _this.tag)&&(identical(other.imagePath, _this.imagePath) || other.imagePath == _this.imagePath)&&(identical(other.isFavorite, _this.isFavorite) || other.isFavorite == _this.isFavorite)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FinanceTransaction;
  return Object.hash(runtimeType,_this.id,_this.type,_this.amount,_this.fee,_this.categoryId,_this.accountId,_this.toAccountId,_this.date,_this.note,_this.description,_this.tag,_this.imagePath,_this.isFavorite,_this.updatedAt);
}

@override
String toString() {
  final _this = this as FinanceTransaction;
  return 'FinanceTransaction(id: ${_this.id}, type: ${_this.type}, amount: ${_this.amount}, fee: ${_this.fee}, categoryId: ${_this.categoryId}, accountId: ${_this.accountId}, toAccountId: ${_this.toAccountId}, date: ${_this.date}, note: ${_this.note}, description: ${_this.description}, tag: ${_this.tag}, imagePath: ${_this.imagePath}, isFavorite: ${_this.isFavorite}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $FinanceTransactionCopyWith<$Res>  {
  factory $FinanceTransactionCopyWith(FinanceTransaction value, $Res Function(FinanceTransaction) _then) = _$FinanceTransactionCopyWithImpl;
@useResult
$Res call({
 String id, FinanceTransactionType type, double amount, double fee, String? categoryId, String accountId, String? toAccountId, DateTime date, String? note, String? description, String? tag, String? imagePath, bool isFavorite, DateTime updatedAt
});




}
/// @nodoc
class _$FinanceTransactionCopyWithImpl<$Res>
    implements $FinanceTransactionCopyWith<$Res> {
  _$FinanceTransactionCopyWithImpl(this._self, this._then);

  final FinanceTransaction _self;
  final $Res Function(FinanceTransaction) _then;

/// Create a copy of FinanceTransaction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? amount = null,Object? fee = null,Object? categoryId = freezed,Object? accountId = null,Object? toAccountId = freezed,Object? date = null,Object? note = freezed,Object? description = freezed,Object? tag = freezed,Object? imagePath = freezed,Object? isFavorite = null,Object? updatedAt = null,}) {
  return _then(FinanceTransaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FinanceTransactionType,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as double,fee: null == fee ? _self.fee : fee // ignore: cast_nullable_to_non_nullable
as double,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,tag: freezed == tag ? _self.tag : tag // ignore: cast_nullable_to_non_nullable
as String?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,isFavorite: null == isFavorite ? _self.isFavorite : isFavorite // ignore: cast_nullable_to_non_nullable
as bool,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FinanceTransaction].
extension FinanceTransactionPatterns on FinanceTransaction {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FinanceTransaction value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FinanceTransaction() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FinanceTransaction value)  $default,){
final _that = this;
switch (_that) {
case _FinanceTransaction():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FinanceTransaction value)?  $default,){
final _that = this;
switch (_that) {
case _FinanceTransaction() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  FinanceTransactionType type,  double amount,  double fee,  String? categoryId,  String accountId,  String? toAccountId,  DateTime date,  String? note,  String? description,  String? tag,  String? imagePath,  bool isFavorite,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FinanceTransaction() when $default != null:
return $default(_that.id,_that.type,_that.amount,_that.fee,_that.categoryId,_that.accountId,_that.toAccountId,_that.date,_that.note,_that.description,_that.tag,_that.imagePath,_that.isFavorite,_that.updatedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  FinanceTransactionType type,  double amount,  double fee,  String? categoryId,  String accountId,  String? toAccountId,  DateTime date,  String? note,  String? description,  String? tag,  String? imagePath,  bool isFavorite,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _FinanceTransaction():
return $default(_that.id,_that.type,_that.amount,_that.fee,_that.categoryId,_that.accountId,_that.toAccountId,_that.date,_that.note,_that.description,_that.tag,_that.imagePath,_that.isFavorite,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  FinanceTransactionType type,  double amount,  double fee,  String? categoryId,  String accountId,  String? toAccountId,  DateTime date,  String? note,  String? description,  String? tag,  String? imagePath,  bool isFavorite,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _FinanceTransaction() when $default != null:
return $default(_that.id,_that.type,_that.amount,_that.fee,_that.categoryId,_that.accountId,_that.toAccountId,_that.date,_that.note,_that.description,_that.tag,_that.imagePath,_that.isFavorite,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FinanceTransaction extends FinanceTransaction {
  const _FinanceTransaction({required this.id, required this.type, required this.amount, this.fee = 0.0, this.categoryId, required this.accountId, this.toAccountId, required this.date, this.note, this.description, this.tag, this.imagePath, this.isFavorite = false, required this.updatedAt}): super._();
  factory _FinanceTransaction.fromJson(Map<String, dynamic> json) => _$FinanceTransactionFromJson(json);

@override final  String id;
@override final  FinanceTransactionType type;
@override final  double amount;
@override@JsonKey() final  double fee;
@override final  String? categoryId;
@override final  String accountId;
@override final  String? toAccountId;
@override final  DateTime date;
@override final  String? note;
@override final  String? description;
@override final  String? tag;
@override final  String? imagePath;
@override@JsonKey() final  bool isFavorite;
@override final  DateTime updatedAt;

/// Create a copy of FinanceTransaction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FinanceTransactionCopyWith<_FinanceTransaction> get copyWith => __$FinanceTransactionCopyWithImpl<_FinanceTransaction>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FinanceTransactionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FinanceTransaction&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.fee, fee) || other.fee == fee)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.toAccountId, toAccountId) || other.toAccountId == toAccountId)&&(identical(other.date, date) || other.date == date)&&(identical(other.note, note) || other.note == note)&&(identical(other.description, description) || other.description == description)&&(identical(other.tag, tag) || other.tag == tag)&&(identical(other.imagePath, imagePath) || other.imagePath == imagePath)&&(identical(other.isFavorite, isFavorite) || other.isFavorite == isFavorite)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,type,amount,fee,categoryId,accountId,toAccountId,date,note,description,tag,imagePath,isFavorite,updatedAt);
}

@override
String toString() {
    return 'FinanceTransaction(id: $id, type: $type, amount: $amount, fee: $fee, categoryId: $categoryId, accountId: $accountId, toAccountId: $toAccountId, date: $date, note: $note, description: $description, tag: $tag, imagePath: $imagePath, isFavorite: $isFavorite, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$FinanceTransactionCopyWith<$Res> implements $FinanceTransactionCopyWith<$Res> {
  factory _$FinanceTransactionCopyWith(_FinanceTransaction value, $Res Function(_FinanceTransaction) _then) = __$FinanceTransactionCopyWithImpl;
@override @useResult
$Res call({
 String id, FinanceTransactionType type, double amount, double fee, String? categoryId, String accountId, String? toAccountId, DateTime date, String? note, String? description, String? tag, String? imagePath, bool isFavorite, DateTime updatedAt
});




}
/// @nodoc
class __$FinanceTransactionCopyWithImpl<$Res>
    implements _$FinanceTransactionCopyWith<$Res> {
  __$FinanceTransactionCopyWithImpl(this._self, this._then);

  final _FinanceTransaction _self;
  final $Res Function(_FinanceTransaction) _then;

/// Create a copy of FinanceTransaction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? amount = null,Object? fee = null,Object? categoryId = freezed,Object? accountId = null,Object? toAccountId = freezed,Object? date = null,Object? note = freezed,Object? description = freezed,Object? tag = freezed,Object? imagePath = freezed,Object? isFavorite = null,Object? updatedAt = null,}) {
  return _then(_FinanceTransaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FinanceTransactionType,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as double,fee: null == fee ? _self.fee : fee // ignore: cast_nullable_to_non_nullable
as double,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,tag: freezed == tag ? _self.tag : tag // ignore: cast_nullable_to_non_nullable
as String?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,isFavorite: null == isFavorite ? _self.isFavorite : isFavorite // ignore: cast_nullable_to_non_nullable
as bool,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
