import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view/widgets/reminder_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

Reminder reminder({
  String name = 'خالد منصور',
  String? plate = 'ج ر 3306',
  DateTime? lastVisit,
  DateTime? since,
  DateTime? due,
  int reminded = 0,
  OilStatus status = OilStatus.due,
}) => Reminder(
  key: 'k',
  customerId: 1,
  name: name,
  phone: '01012345678',
  plate: plate,
  lastVisit: lastVisit ?? DateTime(2026, 8, 12, 15),
  since: since,
  due: due ?? DateTime(2026, 12, 12, 15),
  ownGap: false,
  status: status,
  reminded: reminded,
);

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final name = AppFormat.isolate('خالد منصور');
  final shop = AppFormat.isolate('محل الجنزوري للزيوت');
  final plate = AppFormat.isolate('ج ر 3306');

  setUpAll(() async {
    await initializeDateFormatting();
  });

  group('message', () {
    test('the first reminder names the car and the month of the last change', () {
      expect(
        reminder().message(ar, 'محل الجنزوري للزيوت'),
        'أهلًا يا $name، معاك $shop. آخر مرة غيّرنا زيت عربية $plate كانت في شهر أغسطس، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.',
      );
    });

    test('the second one is a gentle reminder with a way out', () {
      expect(
        reminder(reminded: 1).message(ar, 'محل الجنزوري للزيوت'),
        'أهلًا يا $name، تذكير بسيط من $shop: آخر تغيير زيت لعربية $plate كان في شهر أغسطس. لو غيّرته في مكان تاني، قولّنا ومش هنفكّرك تاني.',
      );
    });

    test('a car with no plate is «عربيتك»', () {
      expect(
        reminder(plate: null).message(ar, 'محل الجنزوري للزيوت'),
        'أهلًا يا $name، معاك $shop. آخر مرة غيّرنا زيت عربيتك كانت في شهر أغسطس، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.',
      );
      expect(
        reminder(plate: null, reminded: 1).message(ar, 'محل الجنزوري للزيوت'),
        'أهلًا يا $name، تذكير بسيط من $shop: آخر تغيير زيت لعربيتك كان في شهر أغسطس. لو غيّرته في مكان تاني، قولّنا ومش هنفكّرك تاني.',
      );
    });

    test('never says a day, a price, «اتبعت» or kilometres', () {
      final text = reminder().message(ar, 'محل');

      expect(text, isNot(contains('اتبعت')));
      expect(text, isNot(contains('كم')));
      expect(text, isNot(contains('ج.م')));
    });
  });

  group('months', () {
    test('a grade interval reads as its months', () {
      expect(
        reminder(
          lastVisit: DateTime(2026, 6, 15),
          due: DateTime(2026, 12, 15),
        ).months,
        6,
      );
      expect(
        reminder(
          lastVisit: DateTime(2026, 8, 12),
          due: DateTime(2026, 12, 12),
        ).months,
        4,
      );
    });

    test(
      'counts from the day the clock restarted, not from the last visit',
      () {
        expect(
          reminder(
            lastVisit: DateTime(2026, 4, 1),
            since: DateTime(2026, 6, 12),
            due: DateTime(2026, 12, 12),
          ).months,
          6,
        );
      },
    );

    test('a rhythm of 103 days is about three months', () {
      expect(
        reminder(
          lastVisit: DateTime(2026, 6, 1),
          due: DateTime(2026, 9, 12),
        ).months,
        3,
      );
    });
  });
}
