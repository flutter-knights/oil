import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../model/supplier_account.dart';
import '../model/supplier_payment.dart';

enum SupplierPaymentStatus { editing, inProgress, saved, failed }

final class SupplierPaymentState extends Equatable {
  final SupplierAccount account;
  final String amount;
  final FieldError? error;
  final SupplierPaymentStatus status;
  final Failure? failure;

  const SupplierPaymentState({
    required this.account,
    this.amount = '',
    this.error,
    this.status = SupplierPaymentStatus.editing,
    this.failure,
  });

  Money? get typed {
    final pounds = DigitsInputFormatter.wholeNumber(amount);
    return pounds == null ? null : Money.pounds(pounds);
  }

  Money? get value {
    final money = typed;
    if (money == null || money.piasters <= 0) return null;
    return money.compareTo(account.remaining) > 0 ? null : money;
  }

  List<SupplierShare> get shares {
    final money = value;
    return money == null ? const [] : account.split(money);
  }

  Money get after => account.remaining - (value ?? Money.zero);

  bool get isBusy =>
      status == SupplierPaymentStatus.inProgress ||
      status == SupplierPaymentStatus.saved;

  SupplierPaymentState copyWith({
    String? amount,
    FieldError? Function()? error,
    SupplierPaymentStatus? status,
    Failure? Function()? failure,
  }) {
    return SupplierPaymentState(
      account: account,
      amount: amount ?? this.amount,
      error: error == null ? this.error : error(),
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [account, amount, error, status, failure];
}
