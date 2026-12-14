import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class SupplierDraft extends Equatable {
  final String name;
  final String? phone;
  final Money? opening;
  final DateTime owedSince;

  const SupplierDraft({
    required this.name,
    this.phone,
    this.opening,
    required this.owedSince,
  });

  @override
  List<Object?> get props => [name, phone, opening, owedSince];
}

class SupplierInvoiceDraft extends Equatable {
  final int supplierId;
  final DateTime createdAt;
  final Money total;
  final Money paidNow;

  const SupplierInvoiceDraft({
    required this.supplierId,
    required this.createdAt,
    required this.total,
    this.paidNow = Money.zero,
  });

  @override
  List<Object?> get props => [supplierId, createdAt, total, paidNow];
}
