import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/widgets/period_navigator.dart';

import '../../support/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<List<String>> pump(
    WidgetTester tester, {
    bool canGoNext = true,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 288,
          child: PeriodNavigator(
            title: 'الأسبوع ده',
            subtitle: '19 سبتمبر – 25 سبتمبر 2026',
            previousTooltip: 'الأسبوع اللي قبله',
            nextTooltip: 'الأسبوع اللي بعده',
            onPrevious: () => taps.add('previous'),
            onNext: canGoNext ? () => taps.add('next') : null,
          ),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    return taps;
  }

  testWidgets(
    'the title and the subtitle read as one node, and both arrows call back',
    (tester) async {
      final taps = await pump(tester);

      expect(
        tester.getSemantics(find.text('الأسبوع ده')),
        same(tester.getSemantics(find.text('19 سبتمبر – 25 سبتمبر 2026'))),
      );

      await tester.tap(find.byTooltip('الأسبوع اللي قبله'));
      await tester.tap(find.byTooltip('الأسبوع اللي بعده'));
      expect(taps, ['previous', 'next']);
    },
  );

  testWidgets('a null onNext disables next', (tester) async {
    final taps = await pump(tester, canGoNext: false);

    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, AppIcons.forward))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('الأسبوع اللي بعده'));
    expect(taps, isEmpty);
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and 1.3x text, previous at the start, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(tester, locale: locale, textScale: 1.3);

        expect(tester.takeException(), isNull);
        final previous = tester.getCenter(find.byIcon(AppIcons.back)).dx;
        final next = tester.getCenter(find.byIcon(AppIcons.forward)).dx;
        expect(
          locale.languageCode == 'ar' ? previous > next : previous < next,
          isTrue,
        );
        await expectMeetsGuidelines(tester);
      },
    );
  }
}
