import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';

import '../../support/pump_app.dart';

Finder _surface() => find
    .descendant(
      of: find.byType(CustomElevatedButton),
      matching: find.byType(Material),
    )
    .first;

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('fires when tapped', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CustomElevatedButton(
              onPressed: () => taps++,
              child: const Text('حفظ'),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('حفظ'));
        expect(taps, 1);
      });

      testWidgets('loading shows a spinner and blocks taps', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CustomElevatedButton(
              isLoading: true,
              onPressed: () => taps++,
              child: const Text('حفظ'),
            ),
            locale: locale,
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('حفظ'), findsNothing);
        await tester.tap(find.byType(CustomElevatedButton));
        expect(taps, 0);
      });

      testWidgets('every variant and size is accessible', (tester) async {
        await tester.pumpWidget(
          testApp(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final variant in ButtonVariant.values)
                  for (final size in ButtonSize.values)
                    CustomElevatedButton(
                      variant: variant,
                      size: size,
                      icon: AppIcons.add,
                      onPressed: () {},
                      child: Text(variant.name),
                    ),
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester, contrast: true);
      });
    });
  }

  testWidgets('a null callback disables the button', (tester) async {
    await tester.pumpWidget(
      testApp(const CustomElevatedButton(onPressed: null, child: Text('حفظ'))),
    );

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
      isFalse,
    );
  });

  testWidgets('each variant builds its Material button', (tester) async {
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            CustomElevatedButton(onPressed: () {}, child: const Text('a')),
            CustomElevatedButton(
              variant: ButtonVariant.tonal,
              onPressed: () {},
              child: const Text('b'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.ghost,
              onPressed: () {},
              child: const Text('c'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.text,
              onPressed: () {},
              child: const Text('d'),
            ),
          ],
        ),
      ),
    );

    expect(find.byType(FilledButton), findsNWidgets(2));
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byType(TextButton), findsOneWidget);
  });

  testWidgets('size sets the visual height; the hit area stays 48', (
    tester,
  ) async {
    for (final size in ButtonSize.values) {
      await tester.pumpWidget(
        testApp(
          CustomElevatedButton(
            size: size,
            onPressed: () {},
            child: const Text('x'),
          ),
        ),
      );

      expect(tester.getSize(_surface()).height, size.height);
      expect(tester.getSize(find.byType(CustomElevatedButton)).height, 48);
    }
  });

  testWidgets('a success tone recolours a tonal button', (tester) async {
    await tester.pumpWidget(
      testApp(
        CustomElevatedButton(
          variant: ButtonVariant.tonal,
          tone: AppTone.success,
          onPressed: () {},
          child: const Text('المخزون'),
        ),
      ),
    );

    expect(tester.widget<Material>(_surface()).color, AppColors.green050);
  });

  testWidgets('a tone recolours a text button and leaves ghost alone', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            CustomElevatedButton(
              variant: ButtonVariant.text,
              tone: AppTone.neutral,
              icon: AppIcons.close,
              onPressed: () {},
              child: const Text('إلغاء'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.text,
              onPressed: () {},
              child: const Text('إضافة صنف'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.ghost,
              tone: AppTone.danger,
              onPressed: () {},
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    Color? colorOf(Finder finder) => tester
        .widget<RichText>(
          find.descendant(of: finder, matching: find.byType(RichText)),
        )
        .text
        .style!
        .color;
    expect(colorOf(find.text('إلغاء')), AppColors.grey500);
    expect(colorOf(find.byIcon(AppIcons.close)), AppColors.grey500);
    expect(colorOf(find.text('إضافة صنف')), AppColors.blue700);
    expect(colorOf(find.text('حذف')), AppColors.grey950);
  });
}
