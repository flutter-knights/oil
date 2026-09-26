import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/card_container.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('is the themed card with no margin', (tester) async {
        await tester.pumpWidget(
          testApp(const CardContainer(child: Text('محتوى')), locale: locale),
        );

        expect(tester.widget<Card>(find.byType(Card)).margin, isNull);
        expect(find.byType(InkWell), findsNothing);
      });

      testWidgets('a tappable card fires and reads as one button', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CardContainer(
              onTap: () => taps++,
              child: const SizedBox(
                width: 200,
                height: 60,
                child: Text('كارت'),
              ),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('كارت'));
        expect(taps, 1);
        await expectMeetsGuidelines(tester, contrast: false);
      });
    });
  }
}
