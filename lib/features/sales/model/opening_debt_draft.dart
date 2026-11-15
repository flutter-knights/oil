import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class OpeningDebtDraft extends Equatable {
  final int? customerId;
  final String customerName;
  final String? phone;
  final String? plate;
  final Money amount;
  final DateTime owedSince;

  const OpeningDebtDraft({
    this.customerId,
    required this.customerName,
    this.phone,
    this.plate,
    required this.amount,
    required this.owedSince,
  });

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phone,
    plate,
    amount,
    owedSince,
  ];
}
