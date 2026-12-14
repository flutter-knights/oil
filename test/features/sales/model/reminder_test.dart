import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/reminder_draft.dart';

import '../../../support/sales.dart';

void main() {
  group('ReminderSpan.dueFrom', () {
    test('every span counts from the sale day', () {
      final day = DateTime(2026, 3, 10, 15, 40);

      expect(ReminderSpan.twoWeeks.dueFrom(day), DateTime(2026, 3, 24));
      expect(ReminderSpan.month.dueFrom(day), DateTime(2026, 4, 10));
      expect(ReminderSpan.twoMonths.dueFrom(day), DateTime(2026, 5, 10));
      expect(ReminderSpan.threeMonths.dueFrom(day), DateTime(2026, 6, 10));
      expect(ReminderSpan.fourMonths.dueFrom(day), DateTime(2026, 7, 10));
      expect(ReminderSpan.sixMonths.dueFrom(day), DateTime(2026, 9, 10));
    });

    test('a year lands on the calendar’s last day', () {
      final day = DateTime(2026, 3, 10);

      expect(ReminderSpan.year.dueFrom(day), DateTime(2027, 3, 10));
      expect(ReminderSpan.year.dueFrom(day), reminderLastDay(day));
    });

    test('a month from 31 January is the last day of February', () {
      expect(
        ReminderSpan.month.dueFrom(DateTime(2026, 1, 31)),
        DateTime(2026, 2, 28),
      );
      expect(
        ReminderSpan.month.dueFrom(DateTime(2028, 1, 31)),
        DateTime(2028, 2, 29),
      );
    });

    test('two weeks from 31 January spills into February', () {
      expect(
        ReminderSpan.twoWeeks.dueFrom(DateTime(2026, 1, 31)),
        DateTime(2026, 2, 14),
      );
    });

    test(
      'the result is its own day’s midnight across the summer-time change',
      () {
        for (final span in ReminderSpan.values) {
          for (final saleDay in [
            DateTime(2026, 3, 24, 18, 30),
            DateTime(2026, 4, 21, 18, 30),
            DateTime(2026, 4, 24, 0, 5),
            DateTime(2026, 10, 25, 23, 59),
            DateTime(2026, 10, 29, 12),
          ]) {
            final due = span.dueFrom(saleDay);

            expect(
              due,
              DateTime(due.year, due.month, due.day),
              reason: '$span from $saleDay',
            );
          }
        }
      },
    );

    test('counts days and months across the summer-time change', () {
      expect(
        ReminderSpan.twoWeeks.dueFrom(DateTime(2026, 4, 21, 18, 30)),
        DateTime(2026, 5, 5),
      );
      expect(
        ReminderSpan.twoWeeks.dueFrom(DateTime(2026, 10, 25, 23, 59)),
        DateTime(2026, 11, 8),
      );
      expect(
        ReminderSpan.month.dueFrom(DateTime(2026, 3, 24, 18, 30)),
        DateTime(2026, 4, 24),
      );
      expect(
        ReminderSpan.month.dueFrom(DateTime(2026, 4, 24, 0, 5)),
        DateTime(2026, 5, 24),
      );
    });
  });

  group('ReminderSpan.forMonths', () {
    test('3, 4 and 6 keep their value and anything else is four months', () {
      expect(ReminderSpan.forMonths(3), ReminderSpan.threeMonths);
      expect(ReminderSpan.forMonths(4), ReminderSpan.fourMonths);
      expect(ReminderSpan.forMonths(6), ReminderSpan.sixMonths);
      expect(ReminderSpan.forMonths(5), ReminderSpan.fourMonths);
      expect(ReminderSpan.forMonths(12), ReminderSpan.year);
    });
  });

  group('ReminderSpan.forGrade', () {
    test('follows the grade’s months, and four with no rule', () {
      expect(ReminderSpan.forGrade('5W-30'), ReminderSpan.sixMonths);
      expect(ReminderSpan.forGrade('10W-40'), ReminderSpan.fourMonths);
      expect(ReminderSpan.forGrade('20W-50'), ReminderSpan.threeMonths);
      expect(ReminderSpan.forGrade(''), ReminderSpan.fourMonths);
    });

    test('a gearbox is a year, with or without a grade', () {
      expect(
        ReminderSpan.forGrade('', kind: OilKind.gearbox),
        ReminderSpan.year,
      );
      expect(
        ReminderSpan.forGrade('80W-90', kind: OilKind.gearbox),
        ReminderSpan.year,
      );
    });
  });

  group('ReminderPick', () {
    final saleDay = DateTime(2026, 11, 14);
    const grade = '10W-40';

    test('with nothing picked it follows the grade', () {
      const pick = ReminderPick(on: true);

      expect(pick.activeSpan(grade), ReminderSpan.fourMonths);
      expect(pick.remindOn(saleDay, grade), DateTime(2027, 3, 14));
    });

    test('a gearbox with nothing picked follows a year', () {
      const pick = ReminderPick(on: true);

      expect(
        pick.activeSpan('80W-90', kind: OilKind.gearbox),
        ReminderSpan.year,
      );
      expect(
        pick.remindOn(saleDay, '80W-90', kind: OilKind.gearbox),
        DateTime(2027, 11, 14),
      );
    });

    test('a picked span clears the picked day', () {
      final pick = ReminderPick(
        on: true,
        day: DateTime(2027, 1, 2),
      ).withSpan(ReminderSpan.twoMonths);

      expect(pick.day, isNull);
      expect(pick.activeSpan(grade), ReminderSpan.twoMonths);
      expect(pick.remindOn(saleDay, grade), DateTime(2027, 1, 14));
    });

    test('a picked day deselects the span and drops the clock', () {
      final pick = const ReminderPick(
        on: true,
      ).withSpan(ReminderSpan.twoWeeks).withDay(DateTime(2027, 3, 20, 9, 30));

      expect(pick.activeSpan(grade), isNull);
      expect(pick.day, DateTime(2027, 3, 20));
      expect(pick.remindOn(saleDay, grade), DateTime(2027, 3, 20));
    });

    test('off has no date, and on again keeps the last choice', () {
      final off = ReminderPick(
        on: true,
        day: DateTime(2027, 3, 20),
      ).withOn(false);

      expect(off.remindOn(saleDay, grade), isNull);
      expect(off.withOn(true).remindOn(saleDay, grade), DateTime(2027, 3, 20));
    });

    test('a picked day outside the picker’s bounds is clamped into them', () {
      DateTime? picked(DateTime day) =>
          ReminderPick(on: true, day: day).remindOn(saleDay, grade);

      expect(picked(saleDay), DateTime(2026, 11, 15));
      expect(picked(DateTime(2026, 10, 1)), DateTime(2026, 11, 15));
      expect(picked(DateTime(2027, 11, 14)), DateTime(2027, 11, 14));
      expect(picked(DateTime(2028, 1, 1)), DateTime(2027, 11, 14));
    });
  });

  group('ReminderSpan.matching', () {
    final saleDay = DateTime(2026, 3, 10, 15, 40);

    test('every span round-trips', () {
      for (final span in ReminderSpan.values) {
        expect(
          ReminderSpan.matching(saleDay, span.dueFrom(saleDay)),
          span,
          reason: '$span',
        );
      }
    });

    test('a stored day with a clock still matches its span', () {
      expect(
        ReminderSpan.matching(saleDay, DateTime(2026, 4, 10, 9, 30)),
        ReminderSpan.month,
      );
    });

    test('a picked day matches none', () {
      expect(ReminderSpan.matching(saleDay, DateTime(2026, 4, 20)), isNull);
    });
  });

  group('the picker bounds', () {
    test('run from the day after the sale to a year after it', () {
      final day = DateTime(2026, 11, 14, 15, 40);

      expect(reminderFirstDay(day), DateTime(2026, 11, 15));
      expect(reminderLastDay(day), DateTime(2027, 11, 14));
    });

    test('cross a month end, a year end and a leap day', () {
      expect(reminderFirstDay(DateTime(2026, 11, 30)), DateTime(2026, 12, 1));
      expect(reminderFirstDay(DateTime(2026, 12, 31)), DateTime(2027, 1, 1));
      expect(reminderLastDay(DateTime(2028, 2, 29)), DateTime(2029, 3, 1));
    });

    test('hold every span from the sale day', () {
      final day = DateTime(2026, 11, 14);

      for (final span in ReminderSpan.values) {
        final due = span.dueFrom(day);
        expect(due.isBefore(reminderFirstDay(day)), isFalse);
        expect(due.isAfter(reminderLastDay(day)), isFalse);
      }
    });
  });

  group('daysBetween', () {
    test('counts calendar days whatever the clock', () {
      expect(daysBetween(DateTime(2026, 3, 10, 23), DateTime(2026, 3, 11)), 1);
      expect(daysBetween(DateTime(2026, 3, 10), DateTime(2026, 3, 10, 23)), 0);
      expect(daysBetween(DateTime(2026, 3, 10), DateTime(2026, 3, 7, 8)), -3);
    });

    test('is not shifted by the summer-time change', () {
      expect(daysBetween(DateTime(2026, 4, 20), DateTime(2026, 4, 30)), 10);
      expect(daysBetween(DateTime(2026, 4, 24), DateTime(2026, 4, 25)), 1);
      expect(daysBetween(DateTime(2026, 10, 25), DateTime(2026, 10, 31)), 6);
      expect(daysBetween(DateTime(2026, 10, 29), DateTime(2026, 10, 30)), 1);
    });

    test('crosses months and years', () {
      expect(daysBetween(DateTime(2026, 12, 25), DateTime(2027, 1, 5)), 11);
      expect(daysBetween(DateTime(2028, 2, 28), DateTime(2028, 3, 1)), 2);
    });
  });

  group('sameCar', () {
    test('spacing and digit shape do not tell plates apart', () {
      expect(sameCar('ق ط ر 1234', 'قطر1234'), isTrue);
      expect(sameCar('ق ط ر 1234', 'ق ط ر ١٢٣٤'), isTrue);
    });

    test('different plates are different cars', () {
      expect(sameCar('ق ط ر 1234', 'ق ط ر 1235'), isFalse);
    });

    test('a missing or blank plate matches any car', () {
      expect(sameCar(null, 'ق ط ر 1234'), isTrue);
      expect(sameCar('', 'ق ط ر 1234'), isTrue);
      expect(sameCar('ق ط ر 1234', null), isTrue);
      expect(sameCar('ق ط ر 1234', '  '), isTrue);
      expect(sameCar(null, null), isTrue);
    });

    test('a plate of dashes or spaces is blank', () {
      for (final blank in [null, '', '  ', '-', ' - ']) {
        expect(isBlankPlate(blank), isTrue, reason: '$blank');
      }
      expect(isBlankPlate('ق ط ر 1234'), isFalse);
    });
  });

  group('Reminder', () {
    test('can send only with a phone', () {
      expect(sampleReminder(phone: '01012345678').canSend, isTrue);
      expect(sampleReminder().canSend, isFalse);
    });

    test('its target carries what the sheet needs', () {
      final reminder = sampleReminder(
        id: 3,
        kind: OilKind.gearbox,
        phone: '01012345678',
      );

      expect(
        reminder.target,
        ReminderTarget(
          saleId: reminder.saleId,
          reminderId: 3,
          kind: OilKind.gearbox,
          customerId: reminder.customerId,
          changedOn: reminder.changedOn,
          oilGrade: reminder.oilGrade,
          remindOn: reminder.remindOn,
          hasPhone: true,
        ),
      );
      expect(sampleReminder().target.hasPhone, isFalse);
      expect(sampleReminder(saleId: null).target.saleId, isNull);
    });

    test('its draft carries the customer, car, kind and days, no phone', () {
      final reminder = sampleReminder(
        saleId: null,
        kind: OilKind.gearbox,
        phone: '01012345678',
      );

      expect(
        reminder.draft,
        ReminderDraft(
          customerId: reminder.customerId,
          customerName: reminder.name,
          plate: reminder.plate,
          kind: OilKind.gearbox,
          changedOn: reminder.changedOn,
          remindOn: reminder.remindOn,
        ),
      );
    });
  });

  group('Invoice.reminderTargets', () {
    test('is empty unless the invoice is an oil change', () {
      final invoice = sampleInvoice(
        lines: [sampleInvoiceLine(sizeMl: 1000, qty: 1)],
      );

      expect(invoice.reminderTargets, isEmpty);
    });

    test('carries the invoice, its grade and its reminder', () {
      final invoice = sampleInvoice(
        id: 1078,
        customerId: 7,
        customerPhone: '01012345678',
        createdAt: DateTime(2026, 3, 10, 15, 40),
        lines: [sampleInvoiceLine()],
        remindOn: DateTime(2026, 7, 10),
      );

      expect(
        invoice.reminderTargets.single,
        ReminderTarget(
          saleId: 1078,
          kind: OilKind.engine,
          customerId: 7,
          changedOn: DateTime(2026, 3, 10),
          oilGrade: '5W-30',
          remindOn: DateTime(2026, 7, 10),
          hasPhone: true,
        ),
      );
    });

    test('is empty for a voided oil change', () {
      final invoice = sampleInvoice(
        lines: [sampleInvoiceLine()],
        isVoided: true,
      );

      expect(invoice.reminderTargets, isEmpty);
    });

    test('has no phone when the customer has none or a blank one', () {
      for (final phone in [null, '', '  ']) {
        final invoice = sampleInvoice(
          customerPhone: phone,
          lines: [sampleInvoiceLine()],
        );

        expect(
          invoice.reminderTargets.single.hasPhone,
          isFalse,
          reason: '$phone',
        );
      }
    });
  });
}
