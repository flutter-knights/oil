import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/search_text.dart';
import '../../sales/model/customer.dart';

enum OpeningDebtField { customerName, phone, plate, amount }

enum OpeningDebtStatus {
  loading,
  loadFailed,
  editing,
  inProgress,
  saved,
  failed,
}

final class OpeningDebtState extends Equatable {
  final List<Customer> customers;
  final Map<OpeningDebtField, String> input;
  final DateTime owedSince;
  final Map<OpeningDebtField, FieldError> errors;
  final bool phoneFromMatch;
  final OpeningDebtStatus status;
  final Failure? failure;
  final int? savedCustomerId;

  const OpeningDebtState({
    this.customers = const [],
    this.input = const {},
    required this.owedSince,
    this.errors = const {},
    this.phoneFromMatch = false,
    this.status = OpeningDebtStatus.loading,
    this.failure,
    this.savedCustomerId,
  });

  String text(OpeningDebtField field) => (input[field] ?? '').trim();

  Customer? get match {
    final name = SearchText.fold(text(OpeningDebtField.customerName));
    if (name.isEmpty) return null;
    for (final customer in customers) {
      if (SearchText.fold(customer.name) == name) return customer;
    }
    return null;
  }

  bool get isBusy =>
      status == OpeningDebtStatus.inProgress ||
      status == OpeningDebtStatus.saved;

  OpeningDebtState copyWith({
    List<Customer>? customers,
    Map<OpeningDebtField, String>? input,
    DateTime? owedSince,
    Map<OpeningDebtField, FieldError>? errors,
    bool? phoneFromMatch,
    OpeningDebtStatus? status,
    Failure? Function()? failure,
    int? savedCustomerId,
  }) {
    return OpeningDebtState(
      customers: customers ?? this.customers,
      input: input ?? this.input,
      owedSince: owedSince ?? this.owedSince,
      errors: errors ?? this.errors,
      phoneFromMatch: phoneFromMatch ?? this.phoneFromMatch,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
      savedCustomerId: savedCustomerId ?? this.savedCustomerId,
    );
  }

  @override
  List<Object?> get props => [
    customers,
    input,
    owedSince,
    errors,
    phoneFromMatch,
    status,
    failure,
    savedCustomerId,
  ];
}
