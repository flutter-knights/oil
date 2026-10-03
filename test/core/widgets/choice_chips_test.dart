import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/widgets/choice_chips.dart';

import '../../support/pump_app.dart';

const _amounts = [(1300, 'كل المتبقي · 1,300'), (500, '500'), (1000, '1,000')];

Color? _fill(WidgetTester tester, String label) {
  final ink = tester.widget<Ink>(
    find.ancestor(of: find.text(label), matching: find.byType(Ink)).first,
  );
  return (ink.decoration! as ShapeDecoration).color;
}

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      Widget chips(ValueChanged<int> onSelected, {double width = 328}) {
        return testApp(
          SizedBox(
            width: width,
            child: ChoiceChips<int>(
              options: _amounts,
              selected: 1000,
              onSelected: onSelected,
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('tapping an option reports its value', (tester) async {
        final picked = <int>[];
        await tester.pumpWidget(chips(picked.add));

        await tester.tap(find.text('500'));
        expect(picked, [500]);
      });

      testWidgets('the selected option is solid and the rest soft', (
        tester,
      ) async {
        await tester.pumpWidget(chips((_) {}));
        await tester.pumpAndSettle();

        expect(_fill(tester, '1,000'), AppColors.blue600);
        expect(_fill(tester, '500'), AppColors.blue100);
        expect(
          tester.getSemantics(find.text('1,000')),
          isSemantics(label: '1,000', isSelected: true, isButton: true),
        );
      });

      testWidgets('a keyboard reaches and picks an option', (tester) async {
        final picked = <int>[];
        await tester.pumpWidget(chips(picked.add));

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(picked, [1300]);
      });

      testWidgets('wraps instead of overflowing at 320 wide', (tester) async {
        await tester.pumpWidget(chips((_) {}, width: 200));

        expect(tester.takeException(), isNull);
      });

      testWidgets('is accessible', (tester) async {
        await tester.pumpWidget(chips((_) {}));

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a label sits above the options', (tester) async {
    await tester.pumpWidget(
      testApp(
        ChoiceChips<String>(
          label: 'اتكتب قبل كده',
          options: const [('tea', 'شاي وقهوة'), ('food', 'أكل')],
          selected: null,
          onSelected: (_) {},
        ),
      ),
    );

    expect(
      tester.getTopLeft(find.text('اتكتب قبل كده')).dy,
      lessThan(tester.getTopLeft(find.text('أكل')).dy),
    );
  });
}
