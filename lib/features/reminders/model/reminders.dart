import 'package:equatable/equatable.dart';

import '../../../core/utils/whatsapp.dart';
import '../../products/model/oil_change.dart';
import '../../sales/model/oil_sale.dart';
import 'reminder_entry.dart';

const recentDays = 14;
const remindersKept = 2;

class Reminder extends Equatable {
  final String key;
  final int customerId;
  final String name;
  final String? phone;
  final String? plate;
  final DateTime lastVisit;
  final DateTime? since;
  final DateTime due;
  final bool ownGap;
  final OilStatus status;
  final int reminded;
  final DateTime? remindedAt;

  const Reminder({
    required this.key,
    required this.customerId,
    required this.name,
    this.phone,
    this.plate,
    required this.lastVisit,
    this.since,
    required this.due,
    required this.ownGap,
    required this.status,
    this.reminded = 0,
    this.remindedAt,
  });

  bool get canSend => whatsappNumber(phone) != null;

  bool get isSecond => reminded > 0;

  @override
  List<Object?> get props => [
    key,
    customerId,
    name,
    phone,
    plate,
    lastVisit,
    since,
    due,
    ownGap,
    status,
    reminded,
    remindedAt,
  ];
}

class Reminders extends Equatable {
  final List<Reminder> due;
  final List<Reminder> noPhone;
  final List<Reminder> recent;

  const Reminders({
    this.due = const [],
    this.noPhone = const [],
    this.recent = const [],
  });

  bool get isEmpty => due.isEmpty && noPhone.isEmpty && recent.isEmpty;

  @override
  List<Object?> get props => [due, noPhone, recent];
}

Reminders buildReminders({
  required Iterable<OilSale> sales,
  required Map<String, ReminderEntry> log,
  required DateTime today,
  required DateTime startedOn,
}) {
  final people = <String, List<OilSale>>{};
  for (final sale in sales) {
    people.putIfAbsent(_identity(sale), () => []).add(sale);
  }
  final due = <Reminder>[];
  final noPhone = <Reminder>[];
  final recent = <Reminder>[];
  for (final person in people.entries) {
    final plates = {
      for (final sale in person.value)
        if (_plateOf(sale) != null) _plateOf(sale)!,
    };
    final cars = <String?, List<OilSale>>{};
    for (final sale in person.value) {
      final plate =
          _plateOf(sale) ?? (plates.length == 1 ? plates.single : null);
      cars.putIfAbsent(plate, () => []).add(sale);
    }
    for (final car in cars.entries) {
      final key = '${person.key}|${car.key ?? ''}';
      final reminder = _reminderFor(
        key,
        car.key,
        car.value..sort((a, b) => a.at.compareTo(b.at)),
        log[key],
        today,
        startedOn,
      );
      if (reminder == null) continue;
      if (!reminder.canSend) {
        noPhone.add(reminder);
      } else if (_isRecent(reminder, today)) {
        recent.add(reminder);
      } else {
        due.add(reminder);
      }
    }
  }
  return Reminders(
    due: _sorted(due),
    noPhone: _sorted(noPhone),
    recent: _sorted(recent),
  );
}

Reminder? _reminderFor(
  String key,
  String? plate,
  List<OilSale> visits,
  ReminderEntry? stored,
  DateTime today,
  DateTime startedOn,
) {
  final last = visits.last;
  final entry = stored?.visitAt == last.at ? stored : null;
  if (entry != null && (entry.stopped || entry.count >= remindersKept)) {
    return null;
  }
  final snooze = entry?.snoozeUntil;
  if (snooze != null && daysUntil(snooze, today) > 0) return null;
  final clock = entry?.clockFrom;
  final since = clock != null && clock.isAfter(last.at) ? clock : last.at;
  final estimate = nextChange(
    last: last.at,
    from: since,
    grade: last.grade,
    earlier: [for (final visit in visits) visit.at],
  );
  final status = statusOn(estimate.due, today);
  if (status == OilStatus.upcoming || status == OilStatus.stale) return null;
  if (daysUntil(estimate.due, startedOn) < 0) return null;
  return Reminder(
    key: key,
    customerId: last.customerId,
    name: last.customerName,
    phone: last.phone,
    plate: plate,
    lastVisit: last.at,
    since: since,
    due: estimate.due,
    ownGap: estimate.ownGap,
    status: status,
    reminded: entry?.count ?? 0,
    remindedAt: entry?.openedAt,
  );
}

bool _isRecent(Reminder reminder, DateTime today) {
  final at = reminder.remindedAt;
  return at != null && daysUntil(today, at) < recentDays;
}

List<Reminder> _sorted(List<Reminder> reminders) => reminders
  ..sort((a, b) {
    final byDue = a.due.compareTo(b.due);
    return byDue != 0 ? byDue : a.name.compareTo(b.name);
  });

String _identity(OilSale sale) =>
    whatsappNumber(sale.phone) ?? 'c${sale.customerId}';

String? _plateOf(OilSale sale) {
  final plate = sale.plate?.trim();
  return plate == null || plate.isEmpty ? null : plate;
}
