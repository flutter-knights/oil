import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class SaleSummary extends Equatable {
  final int id;
  final String customerName;
  final DateTime createdAt;
  final Money total;
  final bool isDebt;
  final String? plate;
  final Money paid;
  final int lineCount;

  const SaleSummary({
    required this.id,
    required this.customerName,
    required this.createdAt,
    required this.total,
    required this.isDebt,
    this.plate,
    required this.paid,
    required this.lineCount,
  });

  Money get remaining => isDebt ? total - paid : Money.zero;

  @override
  List<Object?> get props => [
    id,
    customerName,
    createdAt,
    total,
    isDebt,
    plate,
    paid,
    lineCount,
  ];
}
