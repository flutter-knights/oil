import 'package:equatable/equatable.dart';

import '../../../core/utils/day_clock.dart';
import '../../../core/utils/search_text.dart';
import '../../products/model/oil_change.dart';
import 'reminder_draft.dart';

enum ReminderSpan {
  twoWeeks(0),
  month(1),
  twoMonths(2),
  threeMonths(3),
  fourMonths(4),
  sixMonths(6),
  year(12);

  final int months;

  const ReminderSpan(this.months);

  DateTime dueFrom(DateTime saleDay) => dateOnly(
    months == 0
        ? DateTime(saleDay.year, saleDay.month, saleDay.day + 14)
        : addMonths(saleDay, months),
  );

  static ReminderSpan forMonths(int months) => values.firstWhere(
    (span) => span.months == months,
    orElse: () => fourMonths,
  );

  static ReminderSpan forGrade(String grade, {OilKind kind = OilKind.engine}) =>
      forMonths(intervalMonths(grade, kind: kind));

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

class ReminderPick extends Equatable {
  final bool on;
  final ReminderSpan? span;
  final DateTime? day;

  const ReminderPick({this.on = false, this.span, this.day});

  ReminderSpan? activeSpan(String grade, {OilKind kind = OilKind.engine}) =>
      day == null ? span ?? ReminderSpan.forGrade(grade, kind: kind) : null;

  DateTime? remindOn(
    DateTime saleDay,
    String grade, {
    OilKind kind = OilKind.engine,
  }) {
    if (!on) return null;
    final picked = day;
    if (picked == null) return activeSpan(grade, kind: kind)?.dueFrom(saleDay);
    final first = reminderFirstDay(saleDay);
    final last = reminderLastDay(saleDay);
    return picked.isBefore(first)
        ? first
        : picked.isAfter(last)
        ? last
        : picked;
  }

  ReminderPick withOn(bool on) => ReminderPick(on: on, span: span, day: day);

  ReminderPick withSpan(ReminderSpan span) => ReminderPick(on: on, span: span);

  ReminderPick withDay(DateTime day) =>
      ReminderPick(on: on, span: span, day: dateOnly(day));

  @override
  List<Object?> get props => [on, span, day];
}

bool isBlankPlate(String? plate) => SearchText.fold(plate ?? '').isEmpty;

bool sameCar(String? a, String? b) =>
    isBlankPlate(a) ||
    isBlankPlate(b) ||
    SearchText.fold(a ?? '') == SearchText.fold(b ?? '');

class ReminderTarget extends Equatable {
  final int? saleId;
  final int? reminderId;
  final OilKind kind;
  final int customerId;
  final DateTime changedOn;
  final String oilGrade;
  final DateTime? remindOn;
  final bool hasPhone;

  const ReminderTarget({
    this.saleId,
    this.reminderId,
    required this.kind,
    required this.customerId,
    required this.changedOn,
    required this.oilGrade,
    this.remindOn,
    required this.hasPhone,
  });

  @override
  List<Object?> get props => [
    saleId,
    reminderId,
    kind,
    customerId,
    changedOn,
    oilGrade,
    remindOn,
    hasPhone,
  ];
}

class Reminder extends Equatable {
  final int id;
  final int? saleId;
  final OilKind kind;
  final int customerId;
  final String name;
  final String? phone;
  final String? plate;
  final DateTime changedOn;
  final String oilBrand;
  final String oilGrade;
  final DateTime remindOn;
  final DateTime? sentAt;

  const Reminder({
    required this.id,
    this.saleId,
    this.kind = OilKind.engine,
    required this.customerId,
    required this.name,
    this.phone,
    this.plate,
    required this.changedOn,
    required this.oilBrand,
    required this.oilGrade,
    required this.remindOn,
    this.sentAt,
  });

  bool get canSend => phone != null;

  ReminderTarget get target => ReminderTarget(
    saleId: saleId,
    reminderId: id,
    kind: kind,
    customerId: customerId,
    changedOn: changedOn,
    oilGrade: oilGrade,
    remindOn: remindOn,
    hasPhone: canSend,
  );

  ReminderDraft get draft => ReminderDraft(
    customerId: customerId,
    customerName: name,
    plate: plate,
    kind: kind,
    changedOn: changedOn,
    remindOn: remindOn,
    sentAt: sentAt,
  );

  @override
  List<Object?> get props => [
    id,
    saleId,
    kind,
    customerId,
    name,
    phone,
    plate,
    changedOn,
    oilBrand,
    oilGrade,
    remindOn,
    sentAt,
  ];
}
