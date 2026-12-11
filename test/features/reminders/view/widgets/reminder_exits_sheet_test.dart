import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view/widgets/reminder_exits_sheet.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/reminders.dart';

const _words = {
  'ar': (
    elsewhere: 'غيّرها عند حد تاني',
    elsewhereHint: 'نبدأ العدّاد من النهارده',
    snooze: 'فكّرني بعد أسبوعين',
    snoozeHint: 'يرجع للقايمة يوم 26 ديسمبر',
    stop: 'العربية دي مش هترجع',
    stopHint: 'نبطّل نفكّره بيها، وعربيته التانية زي ما هي',
    note: 'كل اختيار بيتنفّذ فورًا، وبتلاقي «تراجع» تحت.',
    lastChange: 'آخر تغيير 12 أغسطس',
  ),
  'en': (
    elsewhere: 'Changed elsewhere',
    elsewhereHint: 'Start the clock from today',
    snooze: 'Remind me in two weeks',
    snoozeHint: 'Back on the list on 26 December',
    stop: 'This car will not be back',
    stopHint: 'Stop reminding about it; his other car stays',
    note: 'Each choice applies at once, with an undo below.',
    lastChange: 'Last change 12 August',
  ),
};

final _back = DateTime(2026, 12, 26);

class _Result {
  ReminderExit? exit;
  var done = false;
}

Future<_Result> _open(
  WidgetTester tester, {
  Reminder? reminder,
  Locale locale = AppLocales.arabic,
  double textScale = 1,
}) async {
  final result = _Result();
  await tester.pumpWidget(
    testApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result.exit = await showReminderExitsSheet(
              context,
              reminder ?? sampleReminder(),
              _back,
            );
            result.done = true;
          },
          child: const Text('افتح'),
        ),
      ),
      locale: locale,
      textScale: textScale,
    ),
  );
  await tester.tap(find.text('افتح'));
  await tester.pumpAndSettle();
  return result;
}

String _plateAndLastChange(String lastChange) =>
    '${AppFormat.isolate('ح د ر 3306')} · $lastChange';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadAppFonts();
  });

  for (final locale in testLocales) {
    final words = _words[locale.languageCode]!;

    group(locale.languageCode, () {
      testWidgets('names the customer, the car and the last change', (
        tester,
      ) async {
        await _open(tester, locale: locale);

        expect(find.text('خالد منصور'), findsOneWidget);
        expect(
          find.text(_plateAndLastChange(words.lastChange)),
          findsOneWidget,
        );
      });

      testWidgets('a car with no plate shows the last change alone', (
        tester,
      ) async {
        await _open(
          tester,
          reminder: sampleReminder(plate: null),
          locale: locale,
        );

        expect(find.text(words.lastChange), findsOneWidget);
        expect(find.textContaining('3306'), findsNothing);
      });

      testWidgets('offers three options, each with its hint, and the note', (
        tester,
      ) async {
        await _open(tester, locale: locale);

        expect(find.byType(AppListTile), findsNWidgets(3));
        for (final text in [
          words.elsewhere,
          words.elsewhereHint,
          words.snooze,
          words.snoozeHint,
          words.stop,
          words.stopHint,
          words.note,
        ]) {
          expect(find.text(text), findsOneWidget);
        }
        expect(find.byIcon(AppIcons.forward), findsNothing);
        await expectMeetsGuidelines(tester, contrast: true);
      });

      testWidgets('the snooze hint shows the day it comes back', (
        tester,
      ) async {
        await _open(tester, locale: locale);

        expect(find.text(words.snoozeHint), findsOneWidget);
      });

      testWidgets('each option is a button that reads its title and hint', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _open(tester, locale: locale);

        for (final (title, hint) in [
          (words.elsewhere, words.elsewhereHint),
          (words.snooze, words.snoozeHint),
          (words.stop, words.stopHint),
        ]) {
          final node = tester.getSemantics(
            find.widgetWithText(AppListTile, title),
          );
          expect(node.getSemanticsData().label, contains(title));
          expect(node.getSemanticsData().label, contains(hint));
          expect(node, isSemantics(isButton: true, hasTapAction: true));
        }
        handle.dispose();
      });

      for (final (title, exit) in [
        (words.elsewhere, ReminderExit.elsewhere),
        (words.snooze, ReminderExit.snooze),
        (words.stop, ReminderExit.stop),
      ]) {
        testWidgets('tapping «$title» pops ${exit.name} and closes the sheet', (
          tester,
        ) async {
          final result = await _open(tester, locale: locale);
          expect(result.done, isFalse);

          await tester.tap(find.text(title));
          await tester.pumpAndSettle();

          expect(result.done, isTrue);
          expect(result.exit, exit);
          expect(find.byType(AppBottomSheet), findsNothing);
        });
      }

      testWidgets('dismissing it returns null', (tester) async {
        final result = await _open(tester, locale: locale);

        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();

        expect(result.done, isTrue);
        expect(result.exit, isNull);
        expect(find.byType(AppBottomSheet), findsNothing);
      });

      testWidgets('dragging it down returns null', (tester) async {
        final result = await _open(tester, locale: locale);

        await tester.fling(find.text(words.note), const Offset(0, 500), 1000);
        await tester.pumpAndSettle();

        expect(result.done, isTrue);
        expect(result.exit, isNull);
      });

      for (final textScale in [1.0, 1.3]) {
        testWidgets('holds at 320 wide and ${textScale}x text', (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await _open(
            tester,
            reminder: sampleReminder(
              name: 'عبد الرحمن محمد عبد العظيم الشناوي',
            ),
            locale: locale,
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          expect(find.text(words.stopHint), findsOneWidget);
          await expectMeetsGuidelines(tester, contrast: true);
        });
      }
    });
  }
}
