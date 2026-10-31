import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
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

const _costCompared = {
  ProductField.size,
  ProductField.cost,
  ProductField.wholePrice,
  ProductField.literPrice,
};

extension ProductFieldErrors on Map<ProductField, FieldError> {
  Map<ProductField, FieldError> get withoutCostAbove =>
      {...this}..removeWhere((_, error) => error == FieldError.costAbovePrice);

  Map<ProductField, FieldError>? clearedBy(ProductField field) {
    final rest = (_costCompared.contains(field) ? withoutCostAbove : {...this})
      ..remove(field);
    return rest.length == length ? null : rest;
  }
}

enum ProductKind { oil, usedOil, piece }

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
  final bool offersUsedOil;

  const NewProductState({
    this.input = const {},
    this.saleMode = SaleMode.both,
    this.errors = const {},
    this.brands = const [],
    this.match,
    this.status = NewProductStatus.editing,
    this.failure,
    this.kind = ProductKind.oil,
    this.offersUsedOil = false,
  });

  bool get usedOil => kind == ProductKind.usedOil;

  bool get byPiece => kind == ProductKind.piece;

  String text(ProductField field) => (input[field] ?? '').trim();

  int? get sizeMl {
    final litres = double.tryParse(text(ProductField.size));
    return litres == null || litres <= 0 ? null : (litres * 1000).round();
  }

  bool shows(ProductField field) => switch (kind) {
    ProductKind.usedOil => switch (field) {
      ProductField.name || ProductField.size || ProductField.wholePrice => true,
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
    bool? offersUsedOil,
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
      offersUsedOil: offersUsedOil ?? this.offersUsedOil,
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
    offersUsedOil,
  ];
}
