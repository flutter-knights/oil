import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/custom_icon_button.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view/widgets/reminder_tile.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/reminders.dart';

final _today = DateTime(2026, 12, 12);

final _words = {
  'ar': (
    late: 'متأخر',
    due: 'معاده',
    soon: 'قرّب',
    noPhone: 'بدون تليفون',
    remindedToday: 'اتفكّر النهارده',
    reminded: 'اتفكّر 9 ديسمبر',
    ownRhythm: 'على مرّاته',
    every: 'بيغيّر كل 4 شهور',
    lastChange: 'آخر تغيير 12 أغسطس',
    dueAround: 'المعاد يوم 12 ديسمبر تقريبًا',
    wasDueAround: 'المعاد كان يوم 6 ديسمبر تقريبًا',
    send: 'ابعت لـ ${AppFormat.isolate('خالد منصور')}',
  ),
  'en': (
    late: 'Late',
    due: 'Due',
    soon: 'Soon',
    noPhone: 'No phone',
    remindedToday: 'Reminded today',
    reminded: 'Reminded 9 December',
    ownRhythm: 'His own rhythm',
    every: 'Changes every 4 months',
    lastChange: 'Last change 12 August',
    dueAround: 'Due about 12 December',
    wasDueAround: 'Was due about 6 December',
    send: 'Send to ${AppFormat.isolate('خالد منصور')}',
  ),
};

final _late = sampleReminder(
  status: OilStatus.late,
  due: DateTime(2026, 12, 6, 15),
);

Future<void> _pump(
  WidgetTester tester,
  Reminder reminder, {
  Locale locale = AppLocales.arabic,
  bool recent = false,
  double textScale = 1,
  VoidCallback? onMenu,
  VoidCallback? onSend,
}) => tester.pumpWidget(
  testApp(
    SizedBox(
      width: double.infinity,
      child: ReminderTile(
        reminder: reminder,
        today: _today,
        recent: recent,
        onMenu: onMenu ?? () {},
        onSend: onSend ?? () {},
      ),
    ),
    locale: locale,
    textScale: textScale,
  ),
);

CustomBadge _badge(WidgetTester tester) =>
    tester.widget<CustomBadge>(find.byType(CustomBadge));

void _smallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadAppFonts();
  });

  for (final locale in testLocales) {
    final words = _words[locale.languageCode]!;

    group(locale.languageCode, () {
      for (final (label, reminder, text, tone, icon) in [
        ('late', _late, words.late, AppTone.danger, AppIcons.warning),
        ('due', sampleReminder(), words.due, AppTone.warning, AppIcons.droplet),
        (
          'soon',
          sampleReminder(
            status: OilStatus.soon,
            due: DateTime(2026, 12, 25, 15),
          ),
          words.soon,
          AppTone.info,
          AppIcons.calendar,
        ),
      ]) {
        testWidgets('$label wears its own badge, tone and icon', (
          tester,
        ) async {
          await _pump(tester, reminder, locale: locale);

          expect(find.text(text), findsOneWidget);
          expect(find.byType(CustomBadge), findsOneWidget);
          expect(_badge(tester).tone, tone);
          expect(_badge(tester).icon, icon);
          expect(find.byIcon(AppIcons.whatsapp), findsOneWidget);
          await expectMeetsGuidelines(tester, contrast: true);
        });
      }

      for (final phone in [null, '']) {
        testWidgets(
          'a customer with phone ${phone == null ? 'null' : 'empty'} gets the no-phone badge and no WhatsApp button',
          (tester) async {
            await _pump(
              tester,
              sampleReminder(phone: phone, status: OilStatus.late),
              locale: locale,
            );

            expect(find.text(words.noPhone), findsOneWidget);
            expect(find.text(words.late), findsNothing);
            expect(_badge(tester).tone, AppTone.neutral);
            expect(_badge(tester).icon, AppIcons.phoneOff);
            expect(find.byIcon(AppIcons.whatsapp), findsNothing);
            expect(find.byType(CustomIconButton), findsNothing);
            await expectMeetsGuidelines(tester, contrast: true);
          },
        );
      }

      testWidgets('no phone beats a recent reminder', (tester) async {
        await _pump(
          tester,
          sampleReminder(phone: null, remindedAt: _today),
          locale: locale,
          recent: true,
        );

        expect(find.text(words.noPhone), findsOneWidget);
        expect(find.text(words.remindedToday), findsNothing);
      });

      testWidgets('a recent row opened today reads «reminded today»', (
        tester,
      ) async {
        await _pump(
          tester,
          sampleReminder(reminded: 1, remindedAt: DateTime(2026, 12, 12, 9)),
          locale: locale,
          recent: true,
        );

        expect(find.text(words.remindedToday), findsOneWidget);
        expect(_badge(tester).tone, AppTone.neutral);
        expect(_badge(tester).icon, AppIcons.clock);
        expect(find.text(words.due), findsNothing);
        expect(find.byIcon(AppIcons.whatsapp), findsOneWidget);
        await expectMeetsGuidelines(tester, contrast: true);
      });

      testWidgets('a recent row opened earlier reads the day it was opened', (
        tester,
      ) async {
        await _pump(
          tester,
          sampleReminder(reminded: 1, remindedAt: DateTime(2026, 12, 9, 18)),
          locale: locale,
          recent: true,
        );

        expect(find.text(words.reminded), findsOneWidget);
        expect(find.text(words.remindedToday), findsNothing);
      });

      testWidgets('a recent row with no opening day keeps its status badge', (
        tester,
      ) async {
        await _pump(tester, sampleReminder(), locale: locale, recent: true);

        expect(find.text(words.due), findsOneWidget);
      });

      testWidgets('an opening day does not show on a row that is not recent', (
        tester,
      ) async {
        await _pump(
          tester,
          sampleReminder(reminded: 1, remindedAt: DateTime(2026, 12, 1)),
          locale: locale,
        );

        expect(find.text(words.due), findsOneWidget);
        expect(find.text(words.remindedToday), findsNothing);
      });

      testWidgets('«his own rhythm» shows only for an own gap', (tester) async {
        await _pump(tester, sampleReminder(ownGap: true), locale: locale);
        expect(find.text(words.ownRhythm), findsOneWidget);

        await _pump(tester, sampleReminder(), locale: locale);
        expect(find.text(words.ownRhythm), findsNothing);
      });

      testWidgets('the plate shows isolated, and a missing one is left out', (
        tester,
      ) async {
        await _pump(tester, sampleReminder(), locale: locale);
        expect(find.text(AppFormat.isolate('ح د ر 3306')), findsOneWidget);
        expect(
          tester.widget<AppListTile>(find.byType(AppListTile)).subtitle,
          AppFormat.isolate('ح د ر 3306'),
        );

        await _pump(tester, sampleReminder(plate: null), locale: locale);
        expect(find.textContaining('3306'), findsNothing);
        expect(
          tester.widget<AppListTile>(find.byType(AppListTile)).subtitle,
          isNull,
        );
      });

      testWidgets('the lines give the rhythm, the last change and the date', (
        tester,
      ) async {
        await _pump(tester, sampleReminder(), locale: locale);

        expect(find.text(words.every), findsOneWidget);
        expect(find.text(words.lastChange), findsOneWidget);
        expect(find.text(words.dueAround), findsOneWidget);
        expect(find.text(words.wasDueAround), findsNothing);
        expect(find.text('خالد منصور'), findsOneWidget);
      });

      testWidgets('a late row says the date was, not is', (tester) async {
        await _pump(tester, _late, locale: locale);

        expect(find.text(words.wasDueAround), findsOneWidget);
        expect(find.text(words.dueAround), findsNothing);
      });

      testWidgets('the send button names the customer and sends once', (
        tester,
      ) async {
        final calls = <String>[];
        await _pump(
          tester,
          sampleReminder(),
          locale: locale,
          onMenu: () => calls.add('menu'),
          onSend: () => calls.add('send'),
        );

        expect(find.byTooltip(words.send), findsOneWidget);
        await tester.tap(find.byTooltip(words.send));

        expect(calls, ['send']);
      });

      testWidgets('a tap and a long-press on the row open the menu', (
        tester,
      ) async {
        final calls = <String>[];
        await _pump(
          tester,
          sampleReminder(),
          locale: locale,
          onMenu: () => calls.add('menu'),
          onSend: () => calls.add('send'),
        );

        await tester.tap(find.text('خالد منصور'));
        await tester.longPress(find.text('خالد منصور'));

        expect(calls, ['menu', 'menu']);
      });

      testWidgets('a row with no phone still opens the menu', (tester) async {
        final calls = <String>[];
        await _pump(
          tester,
          sampleReminder(phone: null),
          locale: locale,
          onMenu: () => calls.add('menu'),
        );

        await tester.tap(find.text('خالد منصور'));
        await tester.longPress(find.text('خالد منصور'));

        expect(calls, ['menu', 'menu']);
      });

      testWidgets('the row reads as one node: name, badge, plate and lines', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, _late, locale: locale);

        final node = tester.getSemantics(find.byType(ReminderTile));
        final data = node.getSemanticsData();
        final label = data.label;
        final spoken = [
          'خالد منصور',
          words.late,
          AppFormat.isolate('ح د ر 3306'),
          words.every,
          words.lastChange,
          words.wasDueAround,
        ];
        var from = 0;
        for (final part in spoken) {
          final at = label.indexOf(part, from);
          expect(at, isNonNegative, reason: '$part in $label');
          from = at + part.length;
        }
        expect(
          node,
          isSemantics(
            isButton: true,
            hasTapAction: true,
            hasLongPressAction: true,
          ),
        );
        expect(data.tooltip, words.send);
        handle.dispose();
      });

      testWidgets('a screen reader can send through a custom action', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final calls = <String>[];
        await _pump(
          tester,
          sampleReminder(),
          locale: locale,
          onMenu: () => calls.add('menu'),
          onSend: () => calls.add('send'),
        );

        final node = tester.getSemantics(find.byType(ReminderTile));
        final ids = node.getSemanticsData().customSemanticsActionIds!;
        expect(ids, hasLength(1));
        expect(CustomSemanticsAction.getAction(ids.single)!.label, words.send);

        node.owner!.performAction(
          node.id,
          SemanticsAction.customAction,
          ids.single,
        );
        node.owner!.performAction(node.id, SemanticsAction.tap);

        expect(calls, ['send', 'menu']);
        handle.dispose();
      });

      testWidgets('a row with no phone offers no custom action', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, sampleReminder(phone: null), locale: locale);

        final node = tester.getSemantics(find.byType(ReminderTile));

        expect(node.getSemanticsData().customSemanticsActionIds, isEmpty);
        expect(node.getSemanticsData().tooltip, isEmpty);
        handle.dispose();
      });

      testWidgets('the row and the send button are 48 dp tap targets', (
        tester,
      ) async {
        await _pump(tester, sampleReminder(plate: null), locale: locale);

        expect(
          tester.getSize(find.byType(CustomIconButton)),
          const Size.square(48),
        );
        expect(
          tester.getSize(find.byType(AppListTile)).height,
          greaterThanOrEqualTo(48),
        );
        await expectMeetsGuidelines(tester, contrast: true);

        await _pump(tester, sampleReminder(phone: null), locale: locale);

        expect(
          tester.getSize(find.byType(AppListTile)).height,
          greaterThanOrEqualTo(48),
        );
        await expectMeetsGuidelines(tester, contrast: true);
      });

      for (final textScale in [1.0, 1.3]) {
        testWidgets('the longest row holds at 320 wide and ${textScale}x text', (
          tester,
        ) async {
          _smallScreen(tester);
          final reminder = sampleReminder(
            name: 'عبد الرحمن محمد عبد العظيم الشناوي',
            ownGap: true,
            status: OilStatus.late,
            due: DateTime(2026, 12, 6, 15),
            plate: 'ح د ر 3306',
          );

          await _pump(tester, reminder, locale: locale, textScale: textScale);

          expect(tester.takeException(), isNull);
          expect(find.text(words.late), findsOneWidget);
          expect(find.text(words.ownRhythm), findsOneWidget);
          expect(
            find.byTooltip(
              locale == AppLocales.arabic
                  ? 'ابعت لـ ${AppFormat.isolate('عبد الرحمن محمد عبد العظيم الشناوي')}'
                  : 'Send to ${AppFormat.isolate('عبد الرحمن محمد عبد العظيم الشناوي')}',
            ),
            findsOneWidget,
          );
          await expectMeetsGuidelines(tester, contrast: true);
        });

        testWidgets(
          'a recent row and a no-phone row hold at 320 wide and ${textScale}x text',
          (tester) async {
            _smallScreen(tester);

            await _pump(
              tester,
              sampleReminder(reminded: 1, remindedAt: DateTime(2026, 12, 9)),
              locale: locale,
              recent: true,
              textScale: textScale,
            );
            expect(tester.takeException(), isNull);
            expect(find.text(words.reminded), findsOneWidget);
            await expectMeetsGuidelines(tester, contrast: true);

            await _pump(
              tester,
              sampleReminder(phone: null, ownGap: true),
              locale: locale,
              textScale: textScale,
            );
            expect(tester.takeException(), isNull);
            expect(find.text(words.noPhone), findsOneWidget);
            await expectMeetsGuidelines(tester, contrast: true);
          },
        );
      }
    });
  }
}
