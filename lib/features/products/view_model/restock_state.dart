import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../model/product.dart';
import '../model/sale_mode.dart';

enum RestockField { addedSealed, loose, cost }

enum RestockStatus { loading, notFound, editing, inProgress, saved, failed }

final class RestockState extends Equatable {
  final RestockStatus status;
  final Product? product;
  final Map<RestockField, String> input;
  final Map<RestockField, FieldError> errors;
  final FieldError? quantityError;
  final Failure? failure;

  const RestockState({
    this.status = RestockStatus.loading,
    this.product,
    this.input = const {},
    this.errors = const {},
    this.quantityError,
    this.failure,
  });

  String text(RestockField field) => (input[field] ?? '').trim();

  bool get showsLoose => product != null && product!.saleMode != SaleMode.whole;

  int? get addedSealed {
    final value = text(RestockField.addedSealed);
    if (value.isEmpty) return 0;
    final number = DigitsInputFormatter.wholeNumber(value);
    return number == null || number < 0 ? null : number;
  }

  int? get addedLooseMl {
    if (!showsLoose) return 0;
    final value = text(RestockField.loose);
    if (value.isEmpty) return 0;
    final litres = DigitsInputFormatter.decimalNumber(value);
    return litres == null || litres < 0 ? null : (litres * 1000).round();
  }

  bool get isBusy => switch (status) {
    RestockStatus.inProgress || RestockStatus.saved => true,
    _ => false,
  };

  RestockState copyWith({
    RestockStatus? status,
    Product? product,
    Map<RestockField, String>? input,
    Map<RestockField, FieldError>? errors,
    FieldError? Function()? quantityError,
    Failure? Function()? failure,
  }) {
    return RestockState(
      status: status ?? this.status,
      product: product ?? this.product,
      input: input ?? this.input,
      errors: errors ?? this.errors,
      quantityError: quantityError == null
          ? this.quantityError
          : quantityError(),
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [
    status,
    product,
    input,
    errors,
    quantityError,
    failure,
  ];
}
