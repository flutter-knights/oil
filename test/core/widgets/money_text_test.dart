import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/typography_styles.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/money_text.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final symbol = arabic ? 'ج.م' : 'EGP';

    group(locale.languageCode, () {
      testWidgets('the symbol follows the amount in reading order', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(const MoneyText(Money.pounds(12400)), locale: locale),
        );

        final amount = tester.getCenter(find.text('12,400')).dx;
        final currency = tester.getCenter(find.text(symbol)).dx;
        expect(arabic ? currency < amount : currency > amount, isTrue);
      });

      testWidgets('reads as one spoken amount', (tester) async {
        await tester.pumpWidget(
          testApp(const MoneyText(Money.pounds(12400)), locale: locale),
        );

        expect(
          find.bySemanticsLabel(arabic ? '12,400 جنيه' : '12,400 pounds'),
          findsOneWidget,
        );
      });

      testWidgets('the inline form is one text', (tester) async {
        await tester.pumpWidget(
          testApp(
            MoneyText(const Money.pounds(3190), inlineStyle: TS.bold13),
            locale: locale,
          ),
        );

        expect(find.text('3,190 $symbol'), findsOneWidget);
      });

      testWidgets('every size is readable', (tester) async {
        await tester.pumpWidget(
          testApp(
            Column(
              children: [
                for (final size in MoneySize.values)
                  MoneyText(const Money.pounds(1300), size: size),
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester);
      });
    });
  }

  group('suffix pairing matches the Figma money frames', () {
    final expected = {
      MoneySize.md: (22.0, FontWeight.w700, 11.0, FontWeight.w600),
      MoneySize.lg: (24.0, FontWeight.w700, 12.0, FontWeight.w600),
      MoneySize.xl: (28.0, FontWeight.w700, 14.0, FontWeight.w600),
      MoneySize.xxl: (30.0, FontWeight.w700, 15.0, FontWeight.w600),
    };

    expected.forEach((size, pair) {
      final (amountSize, amountWeight, symbolSize, symbolWeight) = pair;

      testWidgets('$size is $amountSize over $symbolSize', (tester) async {
        await tester.pumpWidget(
          testApp(MoneyText(const Money.pounds(1300), size: size)),
        );

        final amount = tester.widget<Text>(find.text('1,300')).style!;
        final currency = tester.widget<Text>(find.text('ج.م')).style!;

        expect(amount.fontSize, amountSize);
        expect(amount.fontWeight, amountWeight);
        expect(currency.fontSize, symbolSize);
        expect(currency.fontWeight, symbolWeight);
      });
    });
  });

  testWidgets('a tone colours the amount', (tester) async {
    await tester.pumpWidget(
      testApp(const MoneyText(Money.pounds(4850), tone: AppTone.danger)),
    );

    expect(
      tester.widget<Text>(find.text('4,850')).style!.color,
      AppColors.red700,
    );
  });

  testWidgets('zero and negatives keep their form', (tester) async {
    await tester.pumpWidget(
      testApp(
        const Column(
          children: [MoneyText(Money.zero), MoneyText(Money.pounds(-1300))],
        ),
      ),
    );

    expect(find.text('0'), findsOneWidget);
    expect(find.text('\u200E-1,300'), findsOneWidget);
  });

  testWidgets('a symbol override replaces the localized one', (tester) async {
    await tester.pumpWidget(
      testApp(const MoneyText(Money.pounds(5), symbol: 'LE')),
    );

    expect(find.text('LE'), findsOneWidget);
  });
}
