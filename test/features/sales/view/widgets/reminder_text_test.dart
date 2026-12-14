import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/view/widgets/reminder_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/sales.dart';

final _today = DateTime(2026, 7, 10, 15, 30);

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  String due(int days, [DateTime? clock]) => sampleReminder(
    remindOn: DateTime(2026, 7, 10 + days),
  ).dueText(ar, clock ?? _today);

  group('dueText in Arabic', () {
    test('today and tomorrow have their own words', () {
      expect(due(0), 'المعاد النهارده');
      expect(due(1), 'المعاد بكره');
    });

    test('a day still ahead counts in days', () {
      expect(due(2), 'المعاد بعد يومين');
      expect(due(3), 'المعاد بعد 3 أيام');
      expect(due(10), 'المعاد بعد 10 أيام');
      expect(due(11), 'المعاد بعد 11 يوم');
      expect(due(100), 'المعاد بعد 100 يوم');
    });

    test('a day that passed counts the days since', () {
      expect(due(-1), 'المعاد عدّى من يوم');
      expect(due(-2), 'المعاد عدّى من يومين');
      expect(due(-3), 'المعاد عدّى من 3 أيام');
      expect(due(-5), 'المعاد عدّى من 5 أيام');
      expect(due(-11), 'المعاد عدّى من 11 يوم');
    });

    test('the clock hour changes nothing', () {
      expect(due(1, DateTime(2026, 7, 10, 23, 59)), 'المعاد بكره');
      expect(due(0, DateTime(2026, 7, 10)), 'المعاد النهارده');
    });
  });

  group('dueText in English', () {
    String english(int days) => sampleReminder(
      remindOn: DateTime(2026, 7, 10 + days),
    ).dueText(en, _today);

    test('every distance reads', () {
      expect(english(0), 'Due today');
      expect(english(1), 'Due tomorrow');
      expect(english(2), 'Due in 2 days');
      expect(english(11), 'Due in 11 days');
      expect(english(-1), 'Overdue by 1 day');
      expect(english(-5), 'Overdue by 5 days');
    });
  });

  group('message', () {
    const shop = 'زيوت التحرير';

    test('names the car by its plate', () {
      final text = sampleReminder().message(ar, shop);

      expect(
        text,
        'أهلًا يا ${AppFormat.isolate('أحمد سعيد')}، معاك ${AppFormat.isolate(shop)}. '
        'آخر مرة غيّرنا زيت عربية ${AppFormat.isolate('ق ط ر 1234')} كانت يوم 10 مارس، '
        'ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.',
      );
    });

    test('a car with no plate is «عربيتك»', () {
      final text = sampleReminder(plate: null).message(ar, shop);

      expect(
        text,
        'أهلًا يا ${AppFormat.isolate('أحمد سعيد')}، معاك ${AppFormat.isolate(shop)}. '
        'آخر مرة غيّرنا زيت عربيتك كانت يوم 10 مارس، '
        'ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.',
      );
    });

    test('a blank plate is no plate', () {
      final blank = sampleReminder(plate: '   ').message(ar, shop);

      expect(blank, sampleReminder(plate: null).message(ar, shop));
    });

    test('a gearbox message, with and without a plate', () {
      final withPlate = sampleReminder(kind: OilKind.gearbox).message(ar, shop);
      final without = sampleReminder(
        kind: OilKind.gearbox,
        plate: null,
      ).message(ar, shop);

      expect(
        withPlate,
        'أهلًا يا ${AppFormat.isolate('أحمد سعيد')}، معاك ${AppFormat.isolate(shop)}. '
        'آخر مرة غيّرنا زيت فتيس عربية ${AppFormat.isolate('ق ط ر 1234')} كانت يوم 10 مارس، '
        'ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.',
      );
      expect(
        without,
        'أهلًا يا ${AppFormat.isolate('أحمد سعيد')}، معاك ${AppFormat.isolate(shop)}. '
        'آخر مرة غيّرنا زيت فتيس عربيتك كانت يوم 10 مارس، '
        'ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.',
      );
    });

    test('a blank plate is no plate on a gearbox message too', () {
      final blank = sampleReminder(
        kind: OilKind.gearbox,
        plate: ' ',
      ).message(ar, shop);

      expect(
        blank,
        sampleReminder(kind: OilKind.gearbox, plate: null).message(ar, shop),
      );
    });

    test(
      'an own-oil engine message uses the engine wording and its change day',
      () {
        final text = sampleReminder(
          saleId: null,
          oilBrand: '',
          oilGrade: '',
          changedOn: DateTime(2026, 5, 2),
        ).message(ar, shop);

        expect(
          text,
          'أهلًا يا ${AppFormat.isolate('أحمد سعيد')}، معاك ${AppFormat.isolate(shop)}. '
          'آخر مرة غيّرنا زيت عربية ${AppFormat.isolate('ق ط ر 1234')} كانت يوم 2 مايو، '
          'ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.',
        );
      },
    );

    test('the day is the sale’s, with its Arabic month', () {
      final text = sampleReminder(
        changedOn: DateTime(2026, 11, 29),
      ).message(ar, shop);

      expect(text, contains('كانت يوم 29 نوفمبر،'));
    });
  });

  group('the row’s pieces', () {
    test('the oil label is the brand and grade, isolated', () {
      expect(sampleReminder().oilLabel, AppFormat.isolate('Castrol 10W-40'));
    });

    test('a grade alone or a brand alone has no stray space', () {
      expect(
        sampleReminder(oilBrand: '').oilLabel,
        AppFormat.isolate('10W-40'),
      );
      expect(
        sampleReminder(oilGrade: '').oilLabel,
        AppFormat.isolate('Castrol'),
      );
    });

    test('an edited product leaves the label empty', () {
      expect(sampleReminder(oilBrand: '', oilGrade: '').oilLabel, isEmpty);
    });

    test('the plate is trimmed, and blank is none', () {
      expect(sampleReminder(plate: ' ق ط ر 1234 ').plateText, 'ق ط ر 1234');
      expect(sampleReminder(plate: ' ').plateText, isNull);
      expect(sampleReminder(plate: null).plateText, isNull);
    });
  });

  group('OilKindText', () {
    test('words each kind in its own keys', () {
      expect(OilKind.engine.switchTitle(ar), 'فكّرني بتغيير الزيت');
      expect(OilKind.gearbox.switchTitle(ar), 'فكّرني بتغيير زيت الفتيس');
      expect(
        OilKind.gearbox.switchTitle(en),
        'Remind me to change the gearbox oil',
      );
      expect(OilKind.engine.sheetTitle(ar), ar.reminderSheetTitle);
      expect(OilKind.gearbox.sheetTitle(ar), ar.reminderSheetTitleGearbox);
      expect(OilKind.engine.nextTitle(ar), ar.reminderNextTitle);
      expect(OilKind.gearbox.nextTitle(ar), ar.reminderNextTitleGearbox);
      expect(OilKind.engine.label(ar), ar.reminderKindEngine);
      expect(OilKind.gearbox.label(ar), ar.reminderKindGearbox);
      expect(OilKind.engine.tag(ar), isNull);
      expect(OilKind.gearbox.tag(ar), ar.reminderGearboxTag);
    });
  });
}
