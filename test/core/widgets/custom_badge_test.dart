import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_badge.dart';

import '../../support/pump_app.dart';

BoxDecoration _decoration(WidgetTester tester) {
  final box = tester.widget<Container>(
    find.descendant(
      of: find.byType(CustomBadge),
      matching: find.byType(Container),
    ),
  );
  return box.decoration! as BoxDecoration;
}

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('a soft badge uses the tone container', (tester) async {
        await tester.pumpWidget(
          testApp(
            const CustomBadge(text: 'الحد 3', tone: AppTone.danger),
            locale: locale,
          ),
        );

        expect(_decoration(tester).color, AppColors.red050);
        expect(
          tester.widget<Text>(find.text('الحد 3')).style!.color,
          AppColors.red700,
        );
      });

      testWidgets('a solid badge is white on the tone fill', (tester) async {
        await tester.pumpWidget(
          testApp(
            const CustomBadge(
              text: 'بالسالب',
              tone: AppTone.danger,
              solid: true,
            ),
            locale: locale,
          ),
        );

        expect(_decoration(tester).color, AppColors.red600);
        expect(
          tester.widget<Text>(find.text('بالسالب')).style!.color,
          AppColors.white,
        );
      });

      testWidgets('every tone is readable', (tester) async {
        await tester.pumpWidget(
          testApp(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tone in AppTone.values) ...[
                  CustomBadge(text: tone.name, tone: tone),
                  CustomBadge(text: tone.name, tone: tone, solid: true),
                ],
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester, contrast: true);
      });
    });
  }

  testWidgets('a badge grows with text scale instead of clipping', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const CustomBadge(text: 'آجل', tone: AppTone.warning),
        textScale: 2,
      ),
    );

    expect(tester.getSize(find.byType(CustomBadge)).height, greaterThan(20));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a badge in a narrow wrap breaks its text instead of overflowing',
    (tester) async {
      await tester.pumpWidget(
        testApp(
          const SizedBox(
            width: 120,
            child: Wrap(
              children: [
                CustomBadge(
                  text: 'اتفكّر 10 ديسمبر الماضي',
                  tone: AppTone.neutral,
                  icon: AppIcons.clock,
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(CustomBadge)).width,
        lessThanOrEqualTo(120),
      );
    },
  );
}
