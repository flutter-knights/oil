import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'sale_line.dart';

class SaleDraft extends Equatable {
  final int? customerId;
  final String customerName;
  final String? phone;
  final bool isDebt;
  final String? plate;
  final Money paidNow;
  final List<SaleLine> lines;
  final DateTime? soldAt;
  final DateTime? remindOn;
  final bool isOilChange;

  const SaleDraft({
    this.customerId,
    required this.customerName,
    this.phone,
    required this.isDebt,
    this.plate,
    required this.paidNow,
    required this.lines,
    this.soldAt,
    this.remindOn,
    this.isOilChange = false,
  });

  Money get total => lines.fold(Money.zero, (sum, line) => sum + line.total);

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phone,
    isDebt,
    plate,
    paidNow,
    lines,
    soldAt,
    remindOn,
    isOilChange,
  ];
}
