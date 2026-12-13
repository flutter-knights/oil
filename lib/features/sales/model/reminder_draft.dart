import 'package:equatable/equatable.dart';

import '../../products/model/oil_change.dart';

class ReminderDraft extends Equatable {
  final int? customerId;
  final String customerName;
  final String? phone;
  final String? plate;
  final OilKind kind;
  final DateTime changedOn;
  final DateTime remindOn;
  final DateTime? sentAt;

  const ReminderDraft({
    this.customerId,
    required this.customerName,
    this.phone,
    this.plate,
    required this.kind,
    required this.changedOn,
    required this.remindOn,
    this.sentAt,
  });

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phone,
    plate,
    kind,
    changedOn,
    remindOn,
    sentAt,
  ];
}
