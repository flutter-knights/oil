import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/sales/view/widgets/day_navigator.dart';

import '../../../../support/pump_app.dart';

final _today = DateTime(2026, 9, 25);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Future<List<String>> pump(
    WidgetTester tester,
    DateTime day, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 288,
          child: DayNavigator(
            day: day,
            today: _today,
            onPrevious: () => taps.add('previous'),
            onNext: () => taps.add('next'),
          ),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    return taps;
  }

  IconButton arrow(WidgetTester tester, IconData icon) =>
      tester.widget(find.widgetWithIcon(IconButton, icon));

  testWidgets('today reads «النهارده» over the full date and stops there', (
    tester,
  ) async {
    final taps = await pump(tester, _today);

    expect(find.text('النهارده'), findsOneWidget);
    expect(find.text('الجمعة 25 سبتمبر 2026'), findsOneWidget);
    expect(arrow(tester, AppIcons.forward).onPressed, isNull);

    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    expect(taps, ['previous']);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('yesterday reads «امبارح» and goes both ways', (tester) async {
    final taps = await pump(tester, DateTime(2026, 9, 24));

    expect(find.text('امبارح'), findsOneWidget);
    expect(find.text('الخميس 24 سبتمبر 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    await tester.tap(find.byTooltip('اليوم اللي بعده'));
    expect(taps, ['previous', 'next']);
  });

  testWidgets('an earlier day reads its day and month', (tester) async {
    await pump(tester, DateTime(2026, 9, 23));

    expect(find.text('23 سبتمبر'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and 1.3x text, previous at the start, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(
          tester,
          DateTime(2026, 9, 24),
          locale: locale,
          textScale: 1.3,
        );

        final previous = tester.getCenter(find.byIcon(AppIcons.back)).dx;
        final next = tester.getCenter(find.byIcon(AppIcons.forward)).dx;
        expect(
          locale.languageCode == 'ar' ? previous > next : previous < next,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
