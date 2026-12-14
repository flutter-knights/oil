import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../products/model/oil_change.dart';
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
  final Map<OilKind, DateTime> remindOn;

  const SaleDraft({
    this.customerId,
    required this.customerName,
    this.phone,
    required this.isDebt,
    this.plate,
    required this.paidNow,
    required this.lines,
    this.soldAt,
    this.remindOn = const {},
  });

  Money get total => lines.fold(Money.zero, (sum, line) => sum + line.total);

  Map<OilKind, OilVisit> get visits =>
      visitsOf([for (final line in lines) line.oilLine]);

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
  ];
}
