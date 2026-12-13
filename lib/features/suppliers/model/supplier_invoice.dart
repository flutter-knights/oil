import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class SupplierInvoice extends Equatable {
  final int id;
  final DateTime createdAt;
  final Money total;
  final Money paid;
  final bool isOpening;

  const SupplierInvoice({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.paid,
    this.isOpening = false,
  });

  Money get remaining => total - paid;

  @override
  List<Object?> get props => [id, createdAt, total, paid, isOpening];
}
