import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_spacing.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/home/view/widgets/home_header.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Future<void> pump(
    WidgetTester tester, {
    String shopName = 'زيوت التحرير',
    Locale locale = AppLocales.arabic,
  }) => tester.pumpWidget(
    testApp(
      Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [HomeHeader(shopName: shopName, today: sampleToday)],
        ),
      ),
      framed: false,
      locale: locale,
    ),
  );

  for (final (locale, name, date) in [
    (AppLocales.arabic, 'Tahrir Oils', 'الجمعة 25 سبتمبر 2026'),
    (AppLocales.english, 'زيوت التحرير', 'Friday 25 September 2026'),
  ]) {
    testWidgets(
      'the given name heads today\'s date as typed, white on blue, ${locale.languageCode}',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pump(tester, shopName: name, locale: locale);

        expect(
          tester.getSemantics(find.text(name)),
          isSemantics(label: name, isHeader: true, namesRoute: true),
        );
        expect(
          tester.widget<Text>(find.text(name)).style!.color,
          AppColors.white,
        );
        expect(
          tester.widget<Text>(find.text(date)).style!.color,
          AppColors.white,
        );
        expect(
          tester
              .widget<ColoredBox>(
                find.descendant(
                  of: find.byType(HomeHeader),
                  matching: find.byType(ColoredBox),
                ),
              )
              .color,
          AppColors.blue600,
        );
        await expectMeetsGuidelines(tester);
        handle.dispose();
      },
    );
  }

  testWidgets('light status-bar icons over a transparent bar', (tester) async {
    await pump(tester);

    const expected = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    );
    expect(SystemChrome.latestStyle, expected);
    expect(
      tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .value,
      expected,
    );
  });

  testWidgets('the blue runs under the status bar and the text below it', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 141);
    tester.view.viewPadding = const FakeViewPadding(top: 141);
    addTearDown(tester.view.reset);
    await pump(tester);

    final inset = 141 / tester.view.devicePixelRatio;
    expect(tester.getTopLeft(find.byType(HomeHeader)).dy, 0);
    expect(
      tester.getTopLeft(find.text('زيوت التحرير')).dy,
      inset + AppSpacing.s16,
    );
  });

  testWidgets('the blue runs under a side cutout and the text clears it', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(left: 141);
    tester.view.viewPadding = const FakeViewPadding(left: 141);
    addTearDown(tester.view.reset);
    await pump(tester, shopName: 'Tahrir Oils', locale: AppLocales.english);

    final inset = 141 / tester.view.devicePixelRatio;
    expect(tester.getTopLeft(find.byType(HomeHeader)).dx, 0);
    expect(
      tester.getTopLeft(find.text('Tahrir Oils')).dx,
      inset + AppSpacing.s16,
    );
  });
}
