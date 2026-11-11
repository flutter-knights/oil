import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_radii.dart';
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

      Widget sized({bool framed = false}) {
        return testApp(
          SizedBox(
            width: 300,
            child: QuantityStepper(
              semanticLabel: 'Castrol GTX',
              value: 2,
              framed: framed,
              onChanged: (_) {},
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

      testWidgets('a format words the value and its neighbours', (
        tester,
      ) async {
        var value = 1;
        await tester.pumpWidget(
          testApp(
            StatefulBuilder(
              builder: (context, setState) => QuantityStepper(
                semanticLabel: 'Castrol GTX',
                value: value,
                min: -2,
                format: (count) => 'x$count',
                onChanged: (next) => setState(() => value = next),
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.text('x1'), findsOneWidget);
        await tester.tap(find.byTooltip(decrease));
        await tester.pump();
        await tester.tap(find.byTooltip(decrease));
        await tester.pump();
        expect(find.text('x-1'), findsOneWidget);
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

      testWidgets('framed fills its slot with the buttons at the ends', (
        tester,
      ) async {
        await tester.pumpWidget(sized(framed: true));

        final box = tester.getRect(find.byType(QuantityStepper));
        final track = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(QuantityStepper),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(box.width, 300);
        expect(
          tester.getRect(find.widgetWithIcon(IconButton, AppIcons.remove)).left,
          moreOrLessEquals(box.left),
        );
        expect(
          tester.getRect(find.widgetWithIcon(IconButton, AppIcons.add)).right,
          moreOrLessEquals(box.right),
        );
        expect(
          tester.getCenter(find.text('2')).dx,
          moreOrLessEquals(box.center.dx),
        );
        expect(
          track.decoration,
          BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: AppColors.grey400),
            borderRadius: BorderRadius.circular(AppRadii.field),
          ),
        );
        await expectMeetsGuidelines(tester);
      });

      testWidgets('unframed keeps the buttons beside the value', (
        tester,
      ) async {
        await tester.pumpWidget(sized());

        final box = tester.getRect(find.byType(QuantityStepper));
        expect(
          tester.getRect(find.widgetWithIcon(IconButton, AppIcons.add)).right -
              box.left,
          lessThan(150),
        );
      });

      testWidgets('is accessible', (tester) async {
        await tester.pumpWidget(stepper());

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a framed value scales down in a narrow slot at 1.3x text', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 110,
          child: QuantityStepper(
            semanticLabel: 'Castrol GTX',
            value: 1000,
            unit: 'لتر',
            framed: true,
            onChanged: (_) {},
          ),
        ),
        textScale: 1.3,
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
