import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/summary_row.dart';

import '../../support/pump_app.dart';

Color? _fill(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(SummaryRow),
          matching: find.byType(Container),
        )
        .first,
  );
  return (box.decoration! as BoxDecoration).color;
}

void main() {
  setUpAll(loadAppFonts);

  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets('the label sits at the start and the amount at the end', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 328,
              child: SummaryRow(
                label: 'إجمالي الصنف',
                amount: Money.pounds(1800),
              ),
            ),
            locale: locale,
          ),
        );

        final label = tester.getCenter(find.text('إجمالي الصنف')).dx;
        final amount = tester.getCenter(find.text('1,800')).dx;
        expect(arabic ? label > amount : label < amount, isTrue);
        expect(_fill(tester), AppColors.grey050);
      });

      testWidgets('reads as one stop', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 328,
              child: SummaryRow(
                label: 'المتبقي عليه بعد الدفعة',
                amount: Money.pounds(300),
              ),
            ),
            locale: locale,
          ),
        );

        expect(
          find.bySemanticsLabel(
            RegExp(
              'المتبقي عليه بعد الدفعة\\s+${arabic ? '300 جنيه' : '300 pounds'}',
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('large text moves the amount to its own line', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 288,
              child: SummaryRow(
                label: 'المتبقي عليه بعد الدفعة',
                amount: Money.pounds(12400),
                badge: CustomBadge(text: 'وفّر 100', tone: AppTone.success),
              ),
            ),
            locale: locale,
            textScale: 1.3,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          tester.getTopLeft(find.text('12,400')).dy,
          greaterThan(
            tester.getBottomLeft(find.text('المتبقي عليه بعد الدفعة')).dy,
          ),
        );
      });

      testWidgets('spans a loose width', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 328,
              child: Column(
                children: [
                  SummaryRow(label: 'إجمالي', amount: Money.pounds(300)),
                ],
              ),
            ),
            locale: locale,
          ),
        );

        expect(tester.getSize(find.byType(SummaryRow)).width, 328);
      });
    });
  }

  testWidgets('a tone tints the box and the amount', (tester) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 328,
          child: SummaryRow(
            label: 'المتبقي عليه بعد الدفعة',
            amount: Money.pounds(300),
            tone: AppTone.danger,
          ),
        ),
      ),
    );

    expect(_fill(tester), AppColors.red050);
    expect(
      tester.widget<Text>(find.text('300')).style!.color,
      AppColors.red700,
    );
    expect(
      tester.widget<Text>(find.text('المتبقي عليه بعد الدفعة')).style!.color,
      AppColors.grey950,
    );
  });

  testWidgets('a badge sits just before the amount', (tester) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 328,
          child: SummaryRow(
            label: 'إجمالي الصنف',
            amount: Money.pounds(1800),
            badge: CustomBadge(text: 'وفّر 100', tone: AppTone.success),
          ),
        ),
      ),
    );

    final badge = tester.getCenter(find.text('وفّر 100')).dx;
    final amount = tester.getCenter(find.text('1,800')).dx;
    final label = tester.getCenter(find.text('إجمالي الصنف')).dx;
    expect(badge > amount && badge < label, isTrue);
  });

  testWidgets('a large amount scales down instead of overflowing', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 328,
          child: SummaryRow(
            label: 'إجمالي الصنف',
            amount: Money.pounds(12345678),
            badge: CustomBadge(text: 'وفّر 100', tone: AppTone.success),
          ),
        ),
        textScale: 3,
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('an amount takes the tone only where it reads on the tint', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 328,
          child: SummaryRow(
            label: 'إجمالي الصنف',
            amount: Money.pounds(1800),
            tone: AppTone.success,
          ),
        ),
      ),
    );

    expect(_fill(tester), AppColors.green050);
    expect(
      tester.widget<Text>(find.text('1,800')).style!.color,
      AppColors.grey950,
    );
  });
}
