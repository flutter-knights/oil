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
  final Failure? failure;

  const RestockState({
    this.status = RestockStatus.loading,
    this.product,
    this.input = const {},
    this.errors = const {},
    this.failure,
  });

  String text(RestockField field) => (input[field] ?? '').trim();

  bool get showsLoose => product != null && product!.saleMode != SaleMode.whole;

  int get addedSealed =>
      DigitsInputFormatter.wholeNumber(text(RestockField.addedSealed)) ?? 0;

  int get addedLooseMl {
    if (!showsLoose) return 0;
    final litres = double.tryParse(text(RestockField.loose));
    return litres == null || litres < 0 ? 0 : (litres * 1000).round();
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
    Failure? Function()? failure,
  }) {
    return RestockState(
      status: status ?? this.status,
      product: product ?? this.product,
      input: input ?? this.input,
      errors: errors ?? this.errors,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [status, product, input, errors, failure];
}
