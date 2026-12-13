import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../model/supplier_account.dart';

enum SupplierInvoiceField { total, paidNow }

enum SupplierInvoiceStatus { editing, inProgress, saved, failed }

final class SupplierInvoiceState extends Equatable {
  final SupplierAccount account;
  final DateTime day;
  final Map<SupplierInvoiceField, String> input;
  final Map<SupplierInvoiceField, FieldError> errors;
  final SupplierInvoiceStatus status;
  final Failure? failure;

  const SupplierInvoiceState({
    required this.account,
    required this.day,
    this.input = const {},
    this.errors = const {},
    this.status = SupplierInvoiceStatus.editing,
    this.failure,
  });

  String text(SupplierInvoiceField field) => (input[field] ?? '').trim();

  Money? get total {
    final pounds = DigitsInputFormatter.wholeNumber(
      text(SupplierInvoiceField.total),
    );
    return pounds == null || pounds <= 0 ? null : Money.pounds(pounds);
  }

  Money? get paidNow {
    final typed = text(SupplierInvoiceField.paidNow);
    if (typed.isEmpty) return Money.zero;
    final pounds = DigitsInputFormatter.wholeNumber(typed);
    return pounds == null ? null : Money.pounds(pounds);
  }

  Money? get left {
    final whole = total;
    final paid = paidNow;
    if (whole == null || paid == null || paid.compareTo(whole) > 0) {
      return null;
    }
    return whole - paid;
  }

  bool get isBusy =>
      status == SupplierInvoiceStatus.inProgress ||
      status == SupplierInvoiceStatus.saved;

  SupplierInvoiceState copyWith({
    DateTime? day,
    Map<SupplierInvoiceField, String>? input,
    Map<SupplierInvoiceField, FieldError>? errors,
    SupplierInvoiceStatus? status,
    Failure? Function()? failure,
  }) {
    return SupplierInvoiceState(
      account: account,
      day: day ?? this.day,
      input: input ?? this.input,
      errors: errors ?? this.errors,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [account, day, input, errors, status, failure];
}
