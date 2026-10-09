import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class ExportSale extends Equatable {
  final int id;
  final DateTime createdAt;
  final String customerName;
  final bool isDebt;
  final Money total;
  final Money paid;
  final Money cost;

  const ExportSale({
    required this.id,
    required this.createdAt,
    required this.customerName,
    required this.isDebt,
    required this.total,
    required this.paid,
    required this.cost,
  });

  Money get remaining => isDebt ? total - paid : Money.zero;

  Money get collected => total - remaining;

  Money get profit => total - cost;

  @override
  List<Object?> get props => [
    id,
    createdAt,
    customerName,
    isDebt,
    total,
    paid,
    cost,
  ];
}
