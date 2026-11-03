// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'finance_category.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FinanceCategory {

 String get id; String get name; FinanceCategoryType get type; String? get icon; String? get color; int get sortOrder; DateTime get updatedAt;
/// Create a copy of FinanceCategory
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FinanceCategoryCopyWith<FinanceCategory> get copyWith => _$FinanceCategoryCopyWithImpl<FinanceCategory>(this as FinanceCategory, _$identity);

  /// Serializes this FinanceCategory to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FinanceCategory;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FinanceCategory&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.icon, _this.icon) || other.icon == _this.icon)&&(identical(other.color, _this.color) || other.color == _this.color)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FinanceCategory;
  return Object.hash(runtimeType,_this.id,_this.name,_this.type,_this.icon,_this.color,_this.sortOrder,_this.updatedAt);
}

@override
String toString() {
  final _this = this as FinanceCategory;
  return 'FinanceCategory(id: ${_this.id}, name: ${_this.name}, type: ${_this.type}, icon: ${_this.icon}, color: ${_this.color}, sortOrder: ${_this.sortOrder}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $FinanceCategoryCopyWith<$Res>  {
  factory $FinanceCategoryCopyWith(FinanceCategory value, $Res Function(FinanceCategory) _then) = _$FinanceCategoryCopyWithImpl;
@useResult
$Res call({
 String id, String name, FinanceCategoryType type, String? icon, String? color, int sortOrder, DateTime updatedAt
});




}
/// @nodoc
class _$FinanceCategoryCopyWithImpl<$Res>
    implements $FinanceCategoryCopyWith<$Res> {
  _$FinanceCategoryCopyWithImpl(this._self, this._then);

  final FinanceCategory _self;
  final $Res Function(FinanceCategory) _then;

/// Create a copy of FinanceCategory
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? type = null,Object? icon = freezed,Object? color = freezed,Object? sortOrder = null,Object? updatedAt = null,}) {
  return _then(FinanceCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FinanceCategoryType,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String?,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FinanceCategory].
extension FinanceCategoryPatterns on FinanceCategory {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FinanceCategory value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FinanceCategory() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FinanceCategory value)  $default,){
final _that = this;
switch (_that) {
case _FinanceCategory():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FinanceCategory value)?  $default,){
final _that = this;
switch (_that) {
case _FinanceCategory() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  FinanceCategoryType type,  String? icon,  String? color,  int sortOrder,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FinanceCategory() when $default != null:
return $default(_that.id,_that.name,_that.type,_that.icon,_that.color,_that.sortOrder,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  FinanceCategoryType type,  String? icon,  String? color,  int sortOrder,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _FinanceCategory():
return $default(_that.id,_that.name,_that.type,_that.icon,_that.color,_that.sortOrder,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  FinanceCategoryType type,  String? icon,  String? color,  int sortOrder,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _FinanceCategory() when $default != null:
return $default(_that.id,_that.name,_that.type,_that.icon,_that.color,_that.sortOrder,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FinanceCategory extends FinanceCategory {
  const _FinanceCategory({required this.id, required this.name, required this.type, this.icon, this.color, this.sortOrder = 0, required this.updatedAt}): super._();
  factory _FinanceCategory.fromJson(Map<String, dynamic> json) => _$FinanceCategoryFromJson(json);

@override final  String id;
@override final  String name;
@override final  FinanceCategoryType type;
@override final  String? icon;
@override final  String? color;
@override@JsonKey() final  int sortOrder;
@override final  DateTime updatedAt;

/// Create a copy of FinanceCategory
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FinanceCategoryCopyWith<_FinanceCategory> get copyWith => __$FinanceCategoryCopyWithImpl<_FinanceCategory>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FinanceCategoryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FinanceCategory&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.color, color) || other.color == color)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,type,icon,color,sortOrder,updatedAt);
}

@override
String toString() {
    return 'FinanceCategory(id: $id, name: $name, type: $type, icon: $icon, color: $color, sortOrder: $sortOrder, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$FinanceCategoryCopyWith<$Res> implements $FinanceCategoryCopyWith<$Res> {
  factory _$FinanceCategoryCopyWith(_FinanceCategory value, $Res Function(_FinanceCategory) _then) = __$FinanceCategoryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, FinanceCategoryType type, String? icon, String? color, int sortOrder, DateTime updatedAt
});




}
/// @nodoc
class __$FinanceCategoryCopyWithImpl<$Res>
    implements _$FinanceCategoryCopyWith<$Res> {
  __$FinanceCategoryCopyWithImpl(this._self, this._then);

  final _FinanceCategory _self;
  final $Res Function(_FinanceCategory) _then;

/// Create a copy of FinanceCategory
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? type = null,Object? icon = freezed,Object? color = freezed,Object? sortOrder = null,Object? updatedAt = null,}) {
  return _then(_FinanceCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FinanceCategoryType,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String?,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
