import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

typedef LatestAllocation = ({Money amount, DateTime paidAt});

class DebtInvoice extends Equatable {
  final int id;
  final DateTime createdAt;
  final String plate;
  final bool isOpening;
  final Money total;
  final Money paid;
  final LatestAllocation? latest;

  const DebtInvoice({
    required this.id,
    required this.createdAt,
    required this.plate,
    this.isOpening = false,
    required this.total,
    required this.paid,
    this.latest,
  });

  Money get remaining => total - paid;

  @override
  List<Object?> get props => [
    id,
    createdAt,
    plate,
    isOpening,
    total,
    paid,
    latest,
  ];
}
