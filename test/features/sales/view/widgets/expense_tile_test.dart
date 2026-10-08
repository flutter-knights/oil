import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/view/widgets/expense_tile.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget tile(
    Expense expense, {
    VoidCallback? onTap,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 288,
      child: ExpenseTile(expense: expense, onTap: onTap ?? () {}),
    ),
    locale: locale,
    textScale: textScale,
  );

  testWidgets(
    'shows the title, the time and a red amount, and opens on a tap',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(tile(sampleExpense(), onTap: () => taps++));

      expect(find.text('شاي وقهوة'), findsOneWidget);
      expect(find.text('11:20 ص'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('50 ج.م')).style!.color,
        AppColors.red700,
      );
      expect(find.byIcon(AppIcons.forward), findsOneWidget);

      await tester.tap(find.text('شاي وقهوة'));
      expect(taps, 1);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('an untitled expense reads «مصروف», and "Expense" in English', (
    tester,
  ) async {
    await tester.pumpWidget(tile(sampleExpense(title: null)));
    expect(find.text('مصروف'), findsOneWidget);

    await tester.pumpWidget(
      tile(sampleExpense(title: null), locale: AppLocales.english),
    );
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('11:20 AM'), findsOneWidget);
    expect(find.text('50 EGP'), findsOneWidget);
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
          sampleExpense(title: 'مواصلات بضاعة من المخزن الرئيسي للمحل'),
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
