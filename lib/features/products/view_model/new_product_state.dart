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

enum NewProductStatus { editing, inProgress, saved, reactivated, failed }

final class NewProductState extends Equatable {
  final Map<ProductField, String> input;
  final SaleMode saleMode;
  final Map<ProductField, FieldError> errors;
  final List<String> brands;
  final Product? match;
  final NewProductStatus status;
  final Failure? failure;
  final bool usedOil;
  final bool offersUsedOil;

  const NewProductState({
    this.input = const {},
    this.saleMode = SaleMode.both,
    this.errors = const {},
    this.brands = const [],
    this.match,
    this.status = NewProductStatus.editing,
    this.failure,
    this.usedOil = false,
    this.offersUsedOil = false,
  });

  String text(ProductField field) => (input[field] ?? '').trim();

  int? get sizeMl {
    final litres = double.tryParse(text(ProductField.size));
    return litres == null || litres <= 0 ? null : (litres * 1000).round();
  }

  bool shows(ProductField field) => usedOil
      ? switch (field) {
          ProductField.name ||
          ProductField.size ||
          ProductField.wholePrice => true,
          _ => false,
        }
      : switch (field) {
          ProductField.wholePrice => saleMode != SaleMode.liter,
          ProductField.literPrice ||
          ProductField.loose => saleMode != SaleMode.whole,
          _ => true,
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
    bool? usedOil,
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
      usedOil: usedOil ?? this.usedOil,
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
    usedOil,
    offersUsedOil,
  ];
}
