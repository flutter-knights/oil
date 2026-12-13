import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class SupplierShare extends Equatable {
  final int invoiceId;
  final DateTime invoiceAt;
  final bool isOpening;
  final Money amount;

  const SupplierShare({
    required this.invoiceId,
    required this.invoiceAt,
    this.isOpening = false,
    required this.amount,
  });

  @override
  List<Object?> get props => [invoiceId, invoiceAt, isOpening, amount];
}

class SupplierPayment extends Equatable {
  final int id;
  final DateTime createdAt;
  final Money amount;
  final List<SupplierShare> shares;
  final bool withInvoice;
  final bool isVoided;

  const SupplierPayment({
    required this.id,
    required this.createdAt,
    required this.amount,
    required this.shares,
    this.withInvoice = false,
    this.isVoided = false,
  });

  @override
  List<Object?> get props => [
    id,
    createdAt,
    amount,
    shares,
    withInvoice,
    isVoided,
  ];
}
