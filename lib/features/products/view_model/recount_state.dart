import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../model/product.dart';
import '../model/sale_mode.dart';

enum RecountField { sealed, loose }

enum RecountStatus {
  loading,
  notFound,
  editing,
  confirmLargeDelta,
  inProgress,
  saved,
  failed,
}

final class RecountState extends Equatable {
  final RecountStatus status;
  final Product? product;
  final Map<RecountField, String> input;
  final Map<RecountField, FieldError> errors;
  final Failure? failure;

  const RecountState({
    this.status = RecountStatus.loading,
    this.product,
    this.input = const {},
    this.errors = const {},
    this.failure,
  });

  String text(RecountField field) => (input[field] ?? '').trim();

  bool get showsLoose {
    final product = this.product;
    return product != null &&
        (product.saleMode != SaleMode.whole || product.looseMl != 0);
  }

  int? get countedSealed {
    final number = DigitsInputFormatter.wholeNumber(text(RecountField.sealed));
    return number == null || number < 0 ? null : number;
  }

  int? get countedLooseMl {
    final product = this.product;
    if (product == null) return null;
    if (!showsLoose) return product.looseMl;
    final ml = DigitsInputFormatter.millilitres(text(RecountField.loose));
    return ml == null || ml < 0 ? null : ml;
  }

  Map<RecountField, FieldError> get fieldErrors {
    FieldError unread(RecountField field) =>
        text(field).isEmpty ? FieldError.required : FieldError.invalidNumber;
    return {
      if (countedSealed == null)
        RecountField.sealed: unread(RecountField.sealed),
      if (showsLoose && countedLooseMl == null)
        RecountField.loose: unread(RecountField.loose),
    };
  }

  bool get isInvalid => fieldErrors.containsValue(FieldError.invalidNumber);

  bool get canSubmit => hasChange || isInvalid;

  StockLevel get after => (
    sealedQty: countedSealed ?? product?.sealedQty ?? 0,
    looseMl: countedLooseMl ?? product?.looseMl ?? 0,
  );

  bool get hasChange {
    final product = this.product;
    if (product == null || countedSealed == null || countedLooseMl == null) {
      return false;
    }
    return countedSealed != product.sealedQty ||
        countedLooseMl != product.looseMl;
  }

  bool get isBusy => switch (status) {
    RecountStatus.inProgress || RecountStatus.saved => true,
    _ => false,
  };

  RecountState copyWith({
    RecountStatus? status,
    Product? product,
    Map<RecountField, String>? input,
    Map<RecountField, FieldError>? errors,
    Failure? Function()? failure,
  }) {
    return RecountState(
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
