import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/quantity_stepper.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final increase = arabic ? 'زوّد' : 'Increase';
    final decrease = arabic ? 'قلّل' : 'Decrease';

    group(locale.languageCode, () {
      Widget stepper({int start = 2, int min = 0, int? max}) {
        var value = start;
        return testApp(
          StatefulBuilder(
            builder: (context, setState) => QuantityStepper(
              semanticLabel: 'Castrol GTX',
              value: value,
              min: min,
              max: max,
              unit: 'لتر',
              onChanged: (next) => setState(() => value = next),
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('plus and minus change the value', (tester) async {
        await tester.pumpWidget(stepper());

        await tester.tap(find.byTooltip(increase));
        await tester.pump();
        expect(find.text('3 لتر'), findsOneWidget);
        await tester.tap(find.byTooltip(decrease));
        await tester.pump();
        expect(find.text('2 لتر'), findsOneWidget);
      });

      testWidgets('the buttons disable at the bounds', (tester) async {
        await tester.pumpWidget(stepper(start: 1, min: 1, max: 1));

        final buttons = tester.widgetList<IconButton>(find.byType(IconButton));
        expect(buttons.every((button) => button.onPressed == null), isTrue);
      });

      testWidgets('minus stays on the left in both languages', (tester) async {
        await tester.pumpWidget(stepper());

        expect(
          tester.getCenter(find.byTooltip(decrease)).dx,
          lessThan(tester.getCenter(find.byTooltip(increase)).dx),
        );
      });

      testWidgets('the value reads in the page direction', (tester) async {
        await tester.pumpWidget(stepper());

        final paragraph = tester.renderObject<RenderParagraph>(
          find.text('2 لتر'),
        );
        final digit = paragraph
            .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: 1),
            )
            .single;
        final unit = paragraph
            .getBoxesForSelection(
              const TextSelection(baseOffset: 2, extentOffset: 5),
            )
            .first;
        expect(
          arabic ? digit.left > unit.right : digit.right < unit.left,
          isTrue,
        );
      });

      testWidgets('names the line and exposes its actions', (tester) async {
        await tester.pumpWidget(stepper());

        expect(
          tester.getSemantics(find.byType(QuantityStepper)),
          isSemantics(
            label: 'Castrol GTX',
            value: '2 لتر',
            hasIncreaseAction: true,
            hasDecreaseAction: true,
          ),
        );
      });

      testWidgets('is accessible', (tester) async {
        await tester.pumpWidget(stepper());

        await expectMeetsGuidelines(tester);
      });
    });
  }
}
