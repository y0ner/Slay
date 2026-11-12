// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'finance_account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FinanceAccount {

 String get id; String get name; FinanceAccountType get type; double get initialBalance; double get currentBalance; bool get isHidden; int get sortOrder; DateTime get updatedAt;
/// Create a copy of FinanceAccount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FinanceAccountCopyWith<FinanceAccount> get copyWith => _$FinanceAccountCopyWithImpl<FinanceAccount>(this as FinanceAccount, _$identity);

  /// Serializes this FinanceAccount to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FinanceAccount;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FinanceAccount&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.initialBalance, _this.initialBalance) || other.initialBalance == _this.initialBalance)&&(identical(other.currentBalance, _this.currentBalance) || other.currentBalance == _this.currentBalance)&&(identical(other.isHidden, _this.isHidden) || other.isHidden == _this.isHidden)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FinanceAccount;
  return Object.hash(runtimeType,_this.id,_this.name,_this.type,_this.initialBalance,_this.currentBalance,_this.isHidden,_this.sortOrder,_this.updatedAt);
}

@override
String toString() {
  final _this = this as FinanceAccount;
  return 'FinanceAccount(id: ${_this.id}, name: ${_this.name}, type: ${_this.type}, initialBalance: ${_this.initialBalance}, currentBalance: ${_this.currentBalance}, isHidden: ${_this.isHidden}, sortOrder: ${_this.sortOrder}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $FinanceAccountCopyWith<$Res>  {
  factory $FinanceAccountCopyWith(FinanceAccount value, $Res Function(FinanceAccount) _then) = _$FinanceAccountCopyWithImpl;
@useResult
$Res call({
 String id, String name, FinanceAccountType type, double initialBalance, double currentBalance, bool isHidden, int sortOrder, DateTime updatedAt
});




}
/// @nodoc
class _$FinanceAccountCopyWithImpl<$Res>
    implements $FinanceAccountCopyWith<$Res> {
  _$FinanceAccountCopyWithImpl(this._self, this._then);

  final FinanceAccount _self;
  final $Res Function(FinanceAccount) _then;

/// Create a copy of FinanceAccount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? type = null,Object? initialBalance = null,Object? currentBalance = null,Object? isHidden = null,Object? sortOrder = null,Object? updatedAt = null,}) {
  return _then(FinanceAccount(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FinanceAccountType,initialBalance: null == initialBalance ? _self.initialBalance : initialBalance // ignore: cast_nullable_to_non_nullable
as double,currentBalance: null == currentBalance ? _self.currentBalance : currentBalance // ignore: cast_nullable_to_non_nullable
as double,isHidden: null == isHidden ? _self.isHidden : isHidden // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FinanceAccount].
extension FinanceAccountPatterns on FinanceAccount {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FinanceAccount value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FinanceAccount() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FinanceAccount value)  $default,){
final _that = this;
switch (_that) {
case _FinanceAccount():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FinanceAccount value)?  $default,){
final _that = this;
switch (_that) {
case _FinanceAccount() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  FinanceAccountType type,  double initialBalance,  double currentBalance,  bool isHidden,  int sortOrder,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FinanceAccount() when $default != null:
return $default(_that.id,_that.name,_that.type,_that.initialBalance,_that.currentBalance,_that.isHidden,_that.sortOrder,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  FinanceAccountType type,  double initialBalance,  double currentBalance,  bool isHidden,  int sortOrder,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _FinanceAccount():
return $default(_that.id,_that.name,_that.type,_that.initialBalance,_that.currentBalance,_that.isHidden,_that.sortOrder,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  FinanceAccountType type,  double initialBalance,  double currentBalance,  bool isHidden,  int sortOrder,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _FinanceAccount() when $default != null:
return $default(_that.id,_that.name,_that.type,_that.initialBalance,_that.currentBalance,_that.isHidden,_that.sortOrder,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FinanceAccount extends FinanceAccount {
  const _FinanceAccount({required this.id, required this.name, required this.type, this.initialBalance = 0.0, this.currentBalance = 0.0, this.isHidden = false, this.sortOrder = 0, required this.updatedAt}): super._();
  factory _FinanceAccount.fromJson(Map<String, dynamic> json) => _$FinanceAccountFromJson(json);

@override final  String id;
@override final  String name;
@override final  FinanceAccountType type;
@override@JsonKey() final  double initialBalance;
@override@JsonKey() final  double currentBalance;
@override@JsonKey() final  bool isHidden;
@override@JsonKey() final  int sortOrder;
@override final  DateTime updatedAt;

/// Create a copy of FinanceAccount
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FinanceAccountCopyWith<_FinanceAccount> get copyWith => __$FinanceAccountCopyWithImpl<_FinanceAccount>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FinanceAccountToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FinanceAccount&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.initialBalance, initialBalance) || other.initialBalance == initialBalance)&&(identical(other.currentBalance, currentBalance) || other.currentBalance == currentBalance)&&(identical(other.isHidden, isHidden) || other.isHidden == isHidden)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,type,initialBalance,currentBalance,isHidden,sortOrder,updatedAt);
}

@override
String toString() {
    return 'FinanceAccount(id: $id, name: $name, type: $type, initialBalance: $initialBalance, currentBalance: $currentBalance, isHidden: $isHidden, sortOrder: $sortOrder, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$FinanceAccountCopyWith<$Res> implements $FinanceAccountCopyWith<$Res> {
  factory _$FinanceAccountCopyWith(_FinanceAccount value, $Res Function(_FinanceAccount) _then) = __$FinanceAccountCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, FinanceAccountType type, double initialBalance, double currentBalance, bool isHidden, int sortOrder, DateTime updatedAt
});




}
/// @nodoc
class __$FinanceAccountCopyWithImpl<$Res>
    implements _$FinanceAccountCopyWith<$Res> {
  __$FinanceAccountCopyWithImpl(this._self, this._then);

  final _FinanceAccount _self;
  final $Res Function(_FinanceAccount) _then;

/// Create a copy of FinanceAccount
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? type = null,Object? initialBalance = null,Object? currentBalance = null,Object? isHidden = null,Object? sortOrder = null,Object? updatedAt = null,}) {
  return _then(_FinanceAccount(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FinanceAccountType,initialBalance: null == initialBalance ? _self.initialBalance : initialBalance // ignore: cast_nullable_to_non_nullable
as double,currentBalance: null == currentBalance ? _self.currentBalance : currentBalance // ignore: cast_nullable_to_non_nullable
as double,isHidden: null == isHidden ? _self.isHidden : isHidden // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
