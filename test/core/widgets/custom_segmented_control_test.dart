import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_segmented_control.dart';

import '../../support/pump_app.dart';

const _segments = [('cash', 'كاش'), ('deferred', 'آجل')];

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      Widget control(
        ValueChanged<String> onChanged, {
        bool compact = false,
        bool enabled = true,
      }) {
        return testApp(
          SizedBox(
            width: 200,
            child: CustomSegmentedControl<String>(
              selected: 'cash',
              segments: _segments,
              onSegmentChanged: onChanged,
              compact: compact,
              enabled: enabled,
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('a disabled control ignores taps', (tester) async {
        final picked = <String>[];
        await tester.pumpWidget(control(picked.add, enabled: false));

        await tester.tap(find.text('آجل'), warnIfMissed: false);
        expect(picked, isEmpty);
      });

      testWidgets('selecting another segment reports its value', (
        tester,
      ) async {
        final picked = <String>[];
        await tester.pumpWidget(control(picked.add));

        await tester.tap(find.text('آجل'));
        expect(picked, ['deferred']);
      });

      testWidgets('tapping the selected segment does nothing', (tester) async {
        final picked = <String>[];
        await tester.pumpWidget(control(picked.add));

        await tester.tap(find.text('كاش'));
        expect(picked, isEmpty);
      });

      testWidgets('a keyboard reaches and picks a segment', (tester) async {
        final picked = <String>[];
        await tester.pumpWidget(control(picked.add));

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(picked, ['deferred']);
      });

      testWidgets('the first segment sits at the start', (tester) async {
        await tester.pumpWidget(control((_) {}));

        final first = tester.getCenter(find.text('كاش')).dx;
        final second = tester.getCenter(find.text('آجل')).dx;
        expect(
          locale.languageCode == 'ar' ? first > second : first < second,
          isTrue,
        );
      });

      testWidgets('exposes selection to assistive technology', (tester) async {
        await tester.pumpWidget(control((_) {}));

        expect(
          tester.getSemantics(find.text('كاش')),
          isSemantics(
            label: 'كاش',
            isButton: true,
            isSelected: true,
            isInMutuallyExclusiveGroup: true,
          ),
        );
      });

      testWidgets('is accessible full width and compact', (tester) async {
        await tester.pumpWidget(control((_) {}));
        await expectMeetsGuidelines(tester);

        await tester.pumpWidget(control((_) {}, compact: true));
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
