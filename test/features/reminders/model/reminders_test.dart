import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/reminders/model/reminder_entry.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/sales/model/oil_sale.dart';

final today = DateTime(2026, 12, 12, 10);
final startedOn = DateTime(2026, 6, 1);

OilSale sale({
  int customerId = 1,
  String name = 'خالد منصور',
  String? phone = '01012345678',
  String? plate = 'ج ر 3306',
  DateTime? at,
  String grade = '5W-30',
}) => OilSale(
  customerId: customerId,
  customerName: name,
  phone: phone,
  plate: plate,
  at: at ?? DateTime(2026, 6, 12, 15),
  grade: grade,
);

Reminders build(
  List<OilSale> sales, {
  Map<String, ReminderEntry> log = const {},
  DateTime? start,
}) => buildReminders(
  sales: sales,
  log: log,
  today: today,
  startedOn: start ?? startedOn,
);

void main() {
  group('who is listed', () {
    test('a car whose six months are up today is due', () {
      final result = build([sale()]);

      expect(result.due, hasLength(1));
      final reminder = result.due.single;
      expect(reminder.name, 'خالد منصور');
      expect(reminder.plate, 'ج ر 3306');
      expect(reminder.status, OilStatus.due);
      expect(reminder.lastVisit, DateTime(2026, 6, 12, 15));
      expect(reminder.due, DateTime(2026, 12, 12, 15));
      expect(reminder.ownGap, isFalse);
      expect(reminder.reminded, 0);
    });

    test('a car more than two weeks away, or long past, is not listed', () {
      expect(build([sale(at: DateTime(2026, 7, 1))]).due, isEmpty);
      expect(build([sale(at: DateTime(2026, 2, 1))]).due, isEmpty);
    });

    test('soon and late are listed, the most overdue first', () {
      final result = build([
        sale(plate: 'أ 1', at: DateTime(2026, 6, 20)),
        sale(plate: 'ب 2', at: DateTime(2026, 6, 1)),
        sale(plate: 'ج 3', at: DateTime(2026, 6, 12)),
      ]);

      expect([for (final r in result.due) r.plate], ['ب 2', 'ج 3', 'أ 1']);
      expect(
        [for (final r in result.due) r.status],
        [OilStatus.late, OilStatus.due, OilStatus.soon],
      );
    });

    test('only the latest visit of a car counts', () {
      final result = build([
        sale(at: DateTime(2026, 1, 5)),
        sale(at: DateTime(2026, 10, 1)),
      ]);

      expect(result.due, isEmpty);
    });

    test('a due date before the start day stays hidden', () {
      expect(build([sale()], start: DateTime(2026, 12, 13)).due, isEmpty);
      expect(build([sale()], start: DateTime(2026, 12, 12)).due, hasLength(1));
    });
  });

  group('cars and customers', () {
    test('a customer with two plates has two rows', () {
      final result = build([
        sale(plate: 'أ 1', at: DateTime(2026, 6, 10)),
        sale(plate: 'ب 2', at: DateTime(2026, 6, 14)),
      ]);

      expect(result.due.map((r) => r.plate), ['أ 1', 'ب 2']);
      expect(result.due.map((r) => r.name).toSet(), {'خالد منصور'});
    });

    test('a visit with no plate joins the customer\'s only plate', () {
      final result = build([
        sale(plate: null, at: DateTime(2026, 3, 1)),
        sale(plate: 'ج ر 3306', at: DateTime(2026, 6, 12)),
      ]);

      final reminder = result.due.single;
      expect(reminder.plate, 'ج ر 3306');
      expect(reminder.ownGap, isTrue);
    });

    test('with two plates a visit with none stays a row of its own', () {
      final result = build([
        sale(plate: 'أ 1', at: DateTime(2026, 6, 12)),
        sale(plate: 'ب 2', at: DateTime(2026, 6, 12)),
        sale(plate: null, at: DateTime(2026, 6, 12)),
      ]);

      expect(result.due, hasLength(3));
      expect(result.due.where((r) => r.plate == null), hasLength(1));
    });

    test('an empty plate counts as none', () {
      expect(build([sale(plate: '')]).due.single.plate, isNull);
    });

    test('two customers with one phone are one person', () {
      final result = build([
        sale(customerId: 1, name: 'خالد', at: DateTime(2026, 3, 1)),
        sale(customerId: 2, name: 'خالد منصور'),
      ]);

      final reminder = result.due.single;
      expect(reminder.name, 'خالد منصور');
      expect(reminder.ownGap, isTrue);
    });

    test('two visits use the customer\'s own rhythm', () {
      final result = build([
        sale(at: DateTime(2026, 6, 1)),
        sale(at: DateTime(2026, 9, 12)),
      ]);

      final reminder = result.due.single;
      expect(reminder.ownGap, isTrue);
      expect(reminder.lastVisit, DateTime(2026, 9, 12));
      expect(reminder.due, DateTime(2026, 12, 24));
      expect(reminder.status, OilStatus.soon);
    });
  });

  group('no phone', () {
    test('a customer with no number is listed apart, with no send', () {
      final result = build([sale(phone: null)]);

      expect(result.due, isEmpty);
      expect(result.noPhone.single.canSend, isFalse);
      expect(result.noPhone.single.name, 'خالد منصور');
    });

    test('digits-free or blank phones are no phone', () {
      expect(build([sale(phone: '  ')]).noPhone, hasLength(1));
      expect(build([sale(phone: '-')]).noPhone, hasLength(1));
    });

    test('a customer with no number and no plate is still one row', () {
      final result = build([sale(phone: null, plate: null)]);

      expect(result.noPhone.single.plate, isNull);
    });
  });

  group('the log', () {
    final visit = DateTime(2026, 6, 12, 15);
    ReminderEntry entry({
      int count = 0,
      DateTime? openedAt,
      DateTime? snoozeUntil,
      bool stopped = false,
      DateTime? clockFrom,
      DateTime? visitAt,
    }) => ReminderEntry(
      visitAt: visitAt ?? visit,
      count: count,
      openedAt: openedAt,
      snoozeUntil: snoozeUntil,
      stopped: stopped,
      clockFrom: clockFrom,
    );

    String keyOf(Reminders result) => result.due.single.key;

    test('opened a few days ago moves a row to «اتفكّروا قريب»', () {
      final key = keyOf(build([sale()]));

      final result = build(
        [sale()],
        log: {key: entry(count: 1, openedAt: DateTime(2026, 12, 8))},
      );

      expect(result.due, isEmpty);
      expect(result.recent.single.reminded, 1);
      expect(result.recent.single.remindedAt, DateTime(2026, 12, 8));
    });

    test('two weeks later it is due again, for a second reminder', () {
      final key = keyOf(build([sale()]));

      final result = build(
        [sale()],
        log: {key: entry(count: 1, openedAt: DateTime(2026, 11, 28))},
      );

      expect(result.recent, isEmpty);
      expect(result.due.single.reminded, 1);
      expect(result.due.single.isSecond, isTrue);
    });

    test('after two reminders for one visit it is not listed again', () {
      final key = keyOf(build([sale()]));

      final result = build(
        [sale()],
        log: {key: entry(count: 2, openedAt: DateTime(2026, 11, 1))},
      );

      expect(result.due, isEmpty);
      expect(result.recent, isEmpty);
    });

    test('snoozed hides it until the day, then it returns', () {
      final key = keyOf(build([sale()]));

      expect(
        build(
          [sale()],
          log: {key: entry(snoozeUntil: DateTime(2026, 12, 20))},
        ).due,
        isEmpty,
      );
      expect(
        build(
          [sale()],
          log: {key: entry(snoozeUntil: DateTime(2026, 12, 12))},
        ).due,
        hasLength(1),
      );
    });

    test('stopped hides the car', () {
      final key = keyOf(build([sale()]));

      expect(build([sale()], log: {key: entry(stopped: true)}).due, isEmpty);
    });

    test('a newer visit starts the log over', () {
      final key = keyOf(build([sale()]));

      final result = build(
        [sale(), sale(at: DateTime(2026, 6, 13, 9))],
        log: {key: entry(stopped: true)},
      );

      expect(result.due, hasLength(1));
      expect(result.due.single.status, OilStatus.soon);
    });

    test('changed elsewhere restarts the clock from that day', () {
      final key = keyOf(build([sale()]));

      final result = build(
        [sale()],
        log: {key: entry(clockFrom: DateTime(2026, 12, 12))},
      );

      expect(result.due, isEmpty);
    });

    test(
      'changed elsewhere counts the grade months from that day, not the gap',
      () {
        final first = DateTime(2026, 4, 1, 15);
        final visits = [sale(at: first)];
        final key = build(visits, start: DateTime(2026, 1, 1)).due.single.key;

        final reminder = build(
          visits,
          start: DateTime(2026, 1, 1),
          log: {key: entry(visitAt: first, clockFrom: DateTime(2026, 6, 12))},
        ).due.single;

        expect(reminder.ownGap, isFalse);
        expect(reminder.due, DateTime(2026, 12, 12));
        expect(reminder.status, OilStatus.due);
        expect(reminder.lastVisit, first);
        expect(reminder.since, DateTime(2026, 6, 12));
      },
    );

    test('changed elsewhere keeps his own rhythm from two real visits', () {
      final visits = [
        sale(at: DateTime(2026, 1, 1, 15)),
        sale(at: DateTime(2026, 4, 11, 15)),
      ];
      const key = '201012345678|ج ر 3306';

      final reminder = build(
        visits,
        start: DateTime(2026, 1, 1),
        log: {
          key: entry(
            visitAt: DateTime(2026, 4, 11, 15),
            clockFrom: DateTime(2026, 6, 12),
          ),
        },
      ).due.single;

      expect(reminder.ownGap, isTrue);
      expect(reminder.due, DateTime(2026, 6, 12 + 100));
      expect(reminder.since, DateTime(2026, 6, 12));
    });

    test('a log for another car is ignored', () {
      final result = build([sale()], log: {'nobody|': entry(stopped: true)});

      expect(result.due, hasLength(1));
    });
  });
}
