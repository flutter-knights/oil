import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/typography_styles.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/metric_tile.dart';
import 'package:oil/core/widgets/money_text.dart';

import '../../support/pump_app.dart';

Color? _background(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(MetricTile),
          matching: find.byType(Container),
        )
        .first,
  );
  return (box.decoration! as BoxDecoration).color;
}

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final symbol = arabic ? 'ج.م' : 'EGP';

    group(locale.languageCode, () {
      testWidgets('a large tile shows icon, value and caption', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 174,
              child: MetricTile(
                label: 'العملاء',
                value: '143',
                icon: AppIcons.customers,
                caption: 'الشهر ده',
                large: true,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.byIcon(AppIcons.customers), findsOneWidget);
        expect(find.text('143'), findsOneWidget);
        expect(find.text('الشهر ده'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('a money tile renders MoneyText', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 174,
              child: MetricTile(
                label: 'الديون المستحقة',
                money: Money.pounds(12400),
                tone: AppTone.danger,
                large: true,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.byType(MoneyText), findsOneWidget);
        expect(find.text('12,400'), findsOneWidget);
        expect(find.text(symbol), findsOneWidget);
      });

      testWidgets('inline money is one line at the value size', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 104,
              child: MetricTile(
                label: 'إجمالي اليوم',
                money: Money.pounds(6675),
                inlineMoney: true,
              ),
            ),
            locale: locale,
          ),
        );

        final amount = tester.widget<Text>(find.text('6,675 $symbol'));
        expect(amount.style!.fontSize, TS.bold15.fontSize);
        expect(amount.style!.fontWeight, TS.bold15.fontWeight);
        expect(
          find.bySemanticsLabel(arabic ? '6,675 جنيه' : '6,675 pounds'),
          findsOneWidget,
        );
        await expectMeetsGuidelines(tester);
      });

      testWidgets('a tinted tile colours label and value on the container', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 111,
              child: MetricTile(
                label: 'بعد البيع',
                value: 'سالب 2 لتر',
                tone: AppTone.danger,
                style: MetricTileStyle.tinted,
              ),
            ),
            locale: locale,
          ),
        );

        expect(_background(tester), AppColors.red050);
        expect(
          tester.widget<Text>(find.text('بعد البيع')).style!.color,
          AppColors.red700,
        );
        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a filled tile colours only the value with its tone', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 104,
          child: MetricTile(
            label: 'المتبقي',
            value: '300',
            tone: AppTone.danger,
            style: MetricTileStyle.filled,
          ),
        ),
      ),
    );

    expect(_background(tester), AppColors.grey050);
    expect(
      tester.widget<Text>(find.text('300')).style!.color,
      AppColors.red700,
    );
    expect(
      tester.widget<Text>(find.text('المتبقي')).style!.color,
      AppColors.grey500,
    );
  });

  testWidgets('a narrow tile scales a wide value down at 1.3x text', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 90,
          child: MetricTile(label: 'الإجمالي', money: Money.pounds(1234567)),
        ),
        textScale: 1.3,
      ),
    );

    expect(tester.takeException(), isNull);
  });

  test('takes exactly one of value and money', () {
    expect(
      () => MetricTile(label: 'x', value: '1', money: Money.zero),
      throwsAssertionError,
    );
  });
}
