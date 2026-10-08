import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/invoice.dart';

sealed class InvoiceState extends Equatable {
  const InvoiceState();

  @override
  List<Object?> get props => const [];
}

final class InvoiceLoading extends InvoiceState {
  const InvoiceLoading();
}

final class InvoiceLoaded extends InvoiceState {
  final Invoice invoice;

  const InvoiceLoaded({required this.invoice});

  @override
  List<Object?> get props => [invoice];
}

final class InvoiceError extends InvoiceState {
  final Failure failure;

  const InvoiceError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
