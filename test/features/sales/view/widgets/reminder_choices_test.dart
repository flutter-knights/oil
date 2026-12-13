import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/widgets/choice_chips.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view/widgets/reminder_choices.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/pump_app.dart';

void main() {
  final saleDay = DateTime(2026, 11, 14);
  final firstDay = DateTime(2026, 11, 15);
  final lastDay = DateTime(2027, 11, 14);
  final remindOn = DateTime(2027, 3, 14);

  for (final locale in testLocales) {
    final l10n = lookupAppLocalizations(locale);
    final language = locale.languageCode;

    group(language, () {
      Future<void> pump(
        WidgetTester tester, {
        OilKind kind = OilKind.engine,
        bool on = true,
        ReminderSpan? span = ReminderSpan.fourMonths,
        DateTime? pickedDay,
        DateTime? stored,
        ValueChanged<bool>? onToggled,
        ValueChanged<ReminderSpan>? onSpan,
        ValueChanged<DateTime>? onDayPicked,
      }) => tester.pumpWidget(
        testApp(
          SizedBox(
            width: 328,
            child: ReminderChoices(
              kind: kind,
              on: on,
              onToggled: onToggled ?? (_) {},
              span: span,
              onSpan: onSpan ?? (_) {},
              remindOn: stored ?? pickedDay ?? remindOn,
              pickedDay: pickedDay,
              changedOn: saleDay,
              onDayPicked: onDayPicked ?? (_) {},
            ),
          ),
          locale: locale,
        ),
      );

      testWidgets('off shows only the switch', (tester) async {
        await pump(tester, on: false);

        expect(find.text(l10n.reminderSwitch), findsOneWidget);
        expect(find.byType(Switch), findsOneWidget);
        expect(find.byType(ChoiceChips<ReminderSpan>), findsNothing);
        expect(find.byType(CustomElevatedButton), findsNothing);
        expect(find.textContaining(l10n.reminderPickDay), findsNothing);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('the gearbox switch reads «فكّرني بتغيير زيت الفتيس»', (
        tester,
      ) async {
        await pump(tester, kind: OilKind.gearbox, on: false);

        final title = language == 'ar'
            ? 'فكّرني بتغيير زيت الفتيس'
            : 'Remind me to change the gearbox oil';
        expect(l10n.reminderSwitchGearbox, title);
        expect(find.text(title), findsOneWidget);
        expect(find.text(l10n.reminderSwitch), findsNothing);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('on shows the chips, the day button and the due line', (
        tester,
      ) async {
        await pump(tester);

        expect(find.byType(ChoiceChip), findsNWidgets(7));
        for (final label in [
          l10n.reminderSpanTwoWeeks,
          l10n.reminderSpanMonths(1),
          l10n.reminderSpanMonths(2),
          l10n.reminderSpanMonths(3),
          l10n.reminderSpanMonths(4),
          l10n.reminderSpanMonths(6),
          l10n.reminderSpanYear,
        ]) {
          expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
        }
        expect(
          tester
              .widget<ChoiceChip>(
                find.widgetWithText(ChoiceChip, l10n.reminderSpanMonths(4)),
              )
              .selected,
          isTrue,
        );
        expect(
          find.widgetWithText(CustomElevatedButton, l10n.reminderPickDay),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.reminderDueLine(AppFormat.dayMonth(remindOn, language)),
          ),
          findsOneWidget,
        );
        await expectMeetsGuidelines(tester);
      });

      testWidgets('the year chip «سنة» is last', (tester) async {
        ReminderSpan? span;
        await pump(tester, onSpan: (value) => span = value);

        final last = tester
            .widgetList<ChoiceChip>(find.byType(ChoiceChip))
            .last;
        expect((last.label as Text).data, l10n.reminderSpanYear);

        await tester.tap(find.text(l10n.reminderSpanYear));

        expect(span, ReminderSpan.year);
      });

      testWidgets('the switch and a chip call back', (tester) async {
        bool? toggled;
        ReminderSpan? span;
        await pump(
          tester,
          on: false,
          onToggled: (value) => toggled = value,
          onSpan: (value) => span = value,
        );

        await tester.tap(find.byType(Switch));

        expect(toggled, isTrue);

        await pump(tester, onSpan: (value) => span = value);
        await tester.tap(find.text(l10n.reminderSpanMonths(6)));

        expect(span, ReminderSpan.sixMonths);
      });

      testWidgets('a picked day deselects the chips and names itself', (
        tester,
      ) async {
        await pump(tester, span: null, pickedDay: DateTime(2027, 3, 20));

        expect(
          find.widgetWithText(
            CustomElevatedButton,
            AppFormat.dayMonth(DateTime(2027, 3, 20), language),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.reminderPickDay), findsNothing);
        expect(
          tester
              .widgetList<ChoiceChip>(find.byType(ChoiceChip))
              .where((chip) => chip.selected),
          isEmpty,
        );
      });

      testWidgets('a picked day outside the bounds names the clamped day', (
        tester,
      ) async {
        await pump(tester, span: null, pickedDay: saleDay, stored: firstDay);

        expect(
          find.widgetWithText(
            CustomElevatedButton,
            AppFormat.dayMonth(firstDay, language),
          ),
          findsOneWidget,
        );
        expect(find.text(AppFormat.dayMonth(saleDay, language)), findsNothing);
      });

      testWidgets('the day button opens a calendar bounded by the sale', (
        tester,
      ) async {
        DateTime? picked;
        await pump(tester, onDayPicked: (day) => picked = day);

        await tester.tap(find.text(l10n.reminderPickDay));
        await tester.pumpAndSettle();

        final calendar = tester.widget<CalendarDatePicker>(
          find.byType(CalendarDatePicker),
        );
        expect(calendar.firstDate, firstDay);
        expect(calendar.lastDate, lastDay);
        expect(calendar.initialDate, remindOn);

        final material = MaterialLocalizations.of(
          tester.element(find.byType(DatePickerDialog)),
        );
        await tester.tap(
          find.descendant(
            of: find.byType(CalendarDatePicker),
            matching: find.text(material.formatDecimal(20)),
          ),
        );
        await tester.tap(find.text(material.okButtonLabel));
        await tester.pumpAndSettle();

        expect(picked, DateTime(2027, 3, 20));
      });

      for (final (side, stored, opensOn) in [
        ('before', DateTime(2026, 11, 14), firstDay),
        ('after', DateTime(2027, 12, 1), lastDay),
      ]) {
        testWidgets('a stored day $side the bounds opens on the nearest one', (
          tester,
        ) async {
          await pump(tester, stored: stored);

          await tester.tap(find.text(l10n.reminderPickDay));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            tester
                .widget<CalendarDatePicker>(find.byType(CalendarDatePicker))
                .initialDate,
            opensOn,
          );
        });
      }
    });
  }
}
