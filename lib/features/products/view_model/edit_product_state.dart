import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../model/product.dart';
import '../model/sale_mode.dart';
import 'new_product_state.dart' show ProductField;

enum EditProductStatus {
  loading,
  editing,
  inProgress,
  saved,
  reactivated,
  failed,
}

final class EditProductState extends Equatable {
  final Product? product;
  final SaleMode saleMode;
  final Map<ProductField, String> input;
  final Map<ProductField, String> initial;
  final Map<ProductField, FieldError> errors;
  final List<String> brands;
  final EditProductStatus status;
  final Failure? failure;

  const EditProductState({
    this.product,
    this.saleMode = SaleMode.both,
    this.input = const {},
    this.initial = const {},
    this.errors = const {},
    this.brands = const [],
    this.status = EditProductStatus.loading,
    this.failure,
  });

  bool get usedOil => product?.usedOil ?? false;

  bool get byPiece => product?.byPiece ?? false;

  bool get isStopped => product?.isStopped ?? false;

  String text(ProductField field) => (input[field] ?? '').trim();

  bool get isDirty {
    if (product case final product? when saleMode != product.saleMode) {
      return true;
    }
    if (input.length != initial.length) return true;
    for (final entry in input.entries) {
      if (initial[entry.key] != entry.value) return true;
    }
    return false;
  }

  bool get isBusy => switch (status) {
    EditProductStatus.inProgress ||
    EditProductStatus.saved ||
    EditProductStatus.reactivated => true,
    _ => false,
  };

  bool shows(ProductField field) => usedOil
      ? switch (field) {
          ProductField.name || ProductField.wholePrice => true,
          _ => false,
        }
      : byPiece
      ? switch (field) {
          ProductField.name ||
          ProductField.wholePrice ||
          ProductField.minSealed => true,
          _ => false,
        }
      : switch (field) {
          ProductField.cost ||
          ProductField.sealed ||
          ProductField.loose => false,
          ProductField.wholePrice => saleMode != SaleMode.liter,
          ProductField.literPrice => saleMode != SaleMode.whole,
          _ => true,
        };

  EditProductState copyWith({
    Product? product,
    SaleMode? saleMode,
    Map<ProductField, String>? input,
    Map<ProductField, String>? initial,
    Map<ProductField, FieldError>? errors,
    List<String>? brands,
    EditProductStatus? status,
    Failure? Function()? failure,
  }) {
    return EditProductState(
      product: product ?? this.product,
      saleMode: saleMode ?? this.saleMode,
      input: input ?? this.input,
      initial: initial ?? this.initial,
      errors: errors ?? this.errors,
      brands: brands ?? this.brands,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [
    product,
    saleMode,
    input,
    initial,
    errors,
    brands,
    status,
    failure,
  ];
}
