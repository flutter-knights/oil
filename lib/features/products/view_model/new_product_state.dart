import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../model/product.dart';
import '../model/sale_mode.dart';

enum ProductField {
  name,
  barcode,
  brand,
  grade,
  size,
  cost,
  wholePrice,
  literPrice,
  sealed,
  loose,
  minSealed,
}

const _identityFields = {
  ProductField.brand,
  ProductField.grade,
  ProductField.size,
};

extension ProductFieldErrors on Map<ProductField, FieldError> {
  Map<ProductField, FieldError> clearedBy(ProductField field) =>
      {...this}..removeWhere(
        (key, error) =>
            key == field ||
            (_identityFields.contains(field) &&
                error == FieldError.duplicateProduct),
      );
}

enum ProductKind { oil, usedOil, usedPiece, piece }

enum NewProductStatus { editing, inProgress, saved, reactivated, failed }

final class NewProductState extends Equatable {
  final Map<ProductField, String> input;
  final SaleMode saleMode;
  final Map<ProductField, FieldError> errors;
  final List<String> brands;
  final Product? match;
  final NewProductStatus status;
  final Failure? failure;
  final ProductKind kind;

  const NewProductState({
    this.input = const {},
    this.saleMode = SaleMode.both,
    this.errors = const {},
    this.brands = const [],
    this.match,
    this.status = NewProductStatus.editing,
    this.failure,
    this.kind = ProductKind.oil,
  });

  bool get usedOil =>
      kind == ProductKind.usedOil || kind == ProductKind.usedPiece;

  bool get byPiece =>
      kind == ProductKind.piece || kind == ProductKind.usedPiece;

  String text(ProductField field) => (input[field] ?? '').trim();

  int? get sizeMl {
    final ml = DigitsInputFormatter.millilitres(text(ProductField.size));
    return ml == null || ml <= 0 ? null : ml;
  }

  bool shows(ProductField field) => switch (kind) {
    ProductKind.usedOil => switch (field) {
      ProductField.name || ProductField.size || ProductField.wholePrice => true,
      _ => false,
    },
    ProductKind.usedPiece => switch (field) {
      ProductField.name || ProductField.wholePrice => true,
      _ => false,
    },
    ProductKind.piece => switch (field) {
      ProductField.name ||
      ProductField.cost ||
      ProductField.wholePrice ||
      ProductField.sealed ||
      ProductField.minSealed => true,
      _ => false,
    },
    ProductKind.oil => switch (field) {
      ProductField.wholePrice => saleMode != SaleMode.liter,
      ProductField.literPrice ||
      ProductField.loose => saleMode != SaleMode.whole,
      _ => true,
    },
  };

  bool get isBusy => switch (status) {
    NewProductStatus.inProgress ||
    NewProductStatus.saved ||
    NewProductStatus.reactivated => true,
    NewProductStatus.editing || NewProductStatus.failed => false,
  };

  NewProductState copyWith({
    Map<ProductField, String>? input,
    SaleMode? saleMode,
    Map<ProductField, FieldError>? errors,
    List<String>? brands,
    Product? Function()? match,
    NewProductStatus? status,
    Failure? Function()? failure,
    ProductKind? kind,
  }) {
    return NewProductState(
      input: input ?? this.input,
      saleMode: saleMode ?? this.saleMode,
      errors: errors ?? this.errors,
      brands: brands ?? this.brands,
      match: match == null ? this.match : match(),
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
      kind: kind ?? this.kind,
    );
  }

  @override
  List<Object?> get props => [
    input,
    saleMode,
    errors,
    brands,
    match,
    status,
    failure,
    kind,
  ];
}
