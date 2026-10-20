import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:oil/features/sales/view/widgets/sale_tile.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

final _partial = sampleSummary(
  isDebt: true,
  plate: 'ن ص ق 7310',
  paid: const Money.pounds(1000),
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget tile(
    SaleSummary sale, {
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 288,
      child: SaleTile(sale: sale, onTap: onTap, onLongPress: onLongPress),
    ),
    locale: locale,
    textScale: textScale,
  );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  testWidgets(
    'a part-paid invoice shows its badge, the paid line, the items and the total',
    (tester) async {
      await tester.pumpWidget(tile(_partial));

      expect(find.text('محمد فتحي'), findsOneWidget);
      expect(colorOf(tester, 'آجل جزئي'), AppColors.amber700);
      expect(find.text('فاتورة 1065 · 3:40 م'), findsOneWidget);
      expect(colorOf(tester, 'مدفوع 1,000 · باقي 2,090'), AppColors.amber700);
      expect(find.text('صنفين'), findsOneWidget);
      expect(find.text('3,090 ج.م'), findsOneWidget);
      expect(find.byIcon(AppIcons.forward), findsNothing);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('a cash invoice has a blue badge and no paid line', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(
        sampleSummary(
          id: 1064,
          customerName: 'محمود عبد الله',
          createdAt: DateTime(2026, 9, 25, 14, 15),
          total: const Money.pounds(950),
          lineCount: 1,
        ),
      ),
    );

    expect(colorOf(tester, 'كاش'), AppColors.blue700);
    expect(find.text('فاتورة 1064 · 2:15 م'), findsOneWidget);
    expect(find.textContaining('مدفوع'), findsNothing);
    expect(find.text('صنف واحد'), findsOneWidget);
    expect(find.text('950 ج.م'), findsOneWidget);
  });

  testWidgets('a paid-off invoice has a green «خالصة» badge and no paid line', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(
        sampleSummary(
          isDebt: true,
          plate: 'ن ص ق 7310',
          paid: const Money.pounds(3090),
        ),
      ),
    );

    final badge = tester.widget<CustomBadge>(find.byType(CustomBadge));
    expect((badge.text, badge.tone), ('خالصة', AppTone.success));
    expect(colorOf(tester, 'خالصة'), AppColors.grey950);
    expect(find.textContaining('مدفوع'), findsNothing);
    expect(find.text('صنفين'), findsOneWidget);
    expect(find.text('3,090 ج.م'), findsOneWidget);
  });

  testWidgets('a tap opens the invoice, as one button with no chevron', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(tile(_partial, onTap: () => taps++));

    await tester.tap(find.text('محمد فتحي'));

    expect(taps, 1);
    expect(find.byIcon(AppIcons.forward), findsNothing);
    expect(
      tester.getSemantics(find.byType(SaleTile)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await expectMeetsGuidelines(tester);
    handle.dispose();
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        tile(
          sampleSummary(
            customerName: 'شركة النيل للنقل والتوريدات العامة',
            total: const Money.pounds(123450),
            isDebt: true,
            plate: 'ن ص ق 7310',
            paid: const Money.pounds(45000),
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'a voided sale reads «ملغاة», dimmed, and long-press does nothing',
    (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        tile(
          sampleSummary(isDebt: true, plate: 'ن ص ق 7310', isVoided: true),
          onTap: () {},
          onLongPress: () => pressed++,
        ),
      );

      final badge = tester.widget<CustomBadge>(find.byType(CustomBadge));
      expect(badge.text, 'ملغاة');
      expect(badge.tone, AppTone.danger);
      expect(
        tester
            .widget<Opacity>(
              find.ancestor(
                of: find.byType(AppListTile),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        0.6,
      );

      await tester.longPress(find.text('محمد فتحي'));
      expect(pressed, 0);
    },
  );

  testWidgets('a live sale opens the void sheet on long-press', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      tile(_partial, onTap: () {}, onLongPress: () => pressed++),
    );

    await tester.longPress(find.text('محمد فتحي'));
    expect(pressed, 1);
  });
}
