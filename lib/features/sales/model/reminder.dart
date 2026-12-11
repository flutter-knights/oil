import 'package:equatable/equatable.dart';

import '../../../core/utils/search_text.dart';
import '../../products/model/oil_change.dart';

enum ReminderSpan {
  twoWeeks,
  month,
  twoMonths,
  threeMonths,
  fourMonths,
  sixMonths;

  DateTime dueFrom(DateTime saleDay) {
    final due = switch (this) {
      twoWeeks => DateTime(saleDay.year, saleDay.month, saleDay.day + 14),
      month => addMonths(saleDay, 1),
      twoMonths => addMonths(saleDay, 2),
      threeMonths => addMonths(saleDay, 3),
      fourMonths => addMonths(saleDay, 4),
      sixMonths => addMonths(saleDay, 6),
    };
    return DateTime(due.year, due.month, due.day);
  }

  static ReminderSpan forMonths(int months) => switch (months) {
    3 => threeMonths,
    6 => sixMonths,
    _ => fourMonths,
  };

  static ReminderSpan? matching(DateTime saleDay, DateTime remindOn) {
    for (final span in values) {
      if (daysBetween(span.dueFrom(saleDay), remindOn) == 0) return span;
    }
    return null;
  }
}

int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

DateTime reminderFirstDay(DateTime saleDay) =>
    DateTime(saleDay.year, saleDay.month, saleDay.day + 1);

DateTime reminderLastDay(DateTime saleDay) =>
    DateTime(saleDay.year + 1, saleDay.month, saleDay.day);

bool sameCar(String? a, String? b) {
  final left = SearchText.fold(a ?? '');
  final right = SearchText.fold(b ?? '');
  return left.isEmpty || right.isEmpty || left == right;
}

class ReminderTarget extends Equatable {
  final int saleId;
  final int customerId;
  final DateTime saleDay;
  final String oilGrade;
  final DateTime? remindOn;
  final bool hasPhone;

  const ReminderTarget({
    required this.saleId,
    required this.customerId,
    required this.saleDay,
    required this.oilGrade,
    this.remindOn,
    required this.hasPhone,
  });

  @override
  List<Object?> get props => [
    saleId,
    customerId,
    saleDay,
    oilGrade,
    remindOn,
    hasPhone,
  ];
}

class Reminder extends Equatable {
  final int saleId;
  final int customerId;
  final String name;
  final String? phone;
  final String? plate;
  final DateTime saleDay;
  final String oilBrand;
  final String oilGrade;
  final DateTime remindOn;

  const Reminder({
    required this.saleId,
    required this.customerId,
    required this.name,
    this.phone,
    this.plate,
    required this.saleDay,
    required this.oilBrand,
    required this.oilGrade,
    required this.remindOn,
  });

  bool get canSend => phone != null;

  ReminderTarget get target => ReminderTarget(
    saleId: saleId,
    customerId: customerId,
    saleDay: saleDay,
    oilGrade: oilGrade,
    remindOn: remindOn,
    hasPhone: canSend,
  );

  @override
  List<Object?> get props => [
    saleId,
    customerId,
    name,
    phone,
    plate,
    saleDay,
    oilBrand,
    oilGrade,
    remindOn,
  ];
}
