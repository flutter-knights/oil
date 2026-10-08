import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/view/widgets/deferred_remainder_field.dart';

import '../../../../support/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets(
        'a red box with the amount at the start, the symbol at the end',
        (tester) async {
          await tester.pumpWidget(
            testApp(
              const SizedBox(
                width: 160,
                child: DeferredRemainderField(
                  label: 'الباقي آجل',
                  amount: Money.pounds(2090),
                ),
              ),
              locale: locale,
            ),
          );

          final amount = tester.getRect(find.text('2,090'));
          final symbol = tester.getRect(find.text(arabic ? 'ج.م' : 'EGP'));
          expect(
            arabic ? amount.left > symbol.left : amount.left < symbol.left,
            isTrue,
          );
          final box = find
              .descendant(
                of: find.byType(DeferredRemainderField),
                matching: find.byType(Container),
              )
              .first;
          final decoration =
              tester.widget<Container>(box).decoration! as BoxDecoration;
          expect(decoration.color, AppColors.red050);
          expect(tester.getSize(box).height, greaterThanOrEqualTo(48));
          expect(
            tester.getSemantics(find.byType(DeferredRemainderField)).label,
            allOf(
              contains('الباقي آجل'),
              contains(arabic ? '2,090 جنيه' : '2,090 pounds'),
            ),
          );
        },
      );

      testWidgets('a wide amount fits half of 03 at 320 wide and 1.3x text', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 120,
              child: DeferredRemainderField(
                label: 'الباقي آجل',
                amount: Money.pounds(12090),
              ),
            ),
            locale: locale,
            textScale: 1.3,
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  }
}
