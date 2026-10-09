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

Color? _colorOf(WidgetTester tester, Finder finder) => tester
    .widget<RichText>(
      find.descendant(of: finder, matching: find.byType(RichText)),
    )
    .text
    .style!
    .color;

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

  testWidgets('the icon and the spinner are iconSize square', (tester) async {
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            CustomElevatedButton(
              icon: AppIcons.add,
              onPressed: () {},
              child: const Text('منتج جديد'),
            ),
            CustomElevatedButton(
              isLoading: true,
              onPressed: () {},
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    const square = Size.square(CustomElevatedButton.iconSize);
    expect(CustomElevatedButton.iconSize, 18);
    expect(tester.getSize(find.byIcon(AppIcons.add)), square);
    expect(tester.getSize(find.byType(CircularProgressIndicator)), square);
  });

  testWidgets(
    'a success tone gives a tonal button a green icon over a dark label',
    (tester) async {
      await tester.pumpWidget(
        testApp(
          CustomElevatedButton(
            variant: ButtonVariant.tonal,
            tone: AppTone.success,
            icon: AppIcons.spreadsheet,
            onPressed: () {},
            child: const Text('المخزون'),
          ),
        ),
      );

      expect(tester.widget<Material>(_surface()).color, AppColors.green050);
      expect(
        _colorOf(tester, find.byIcon(AppIcons.spreadsheet)),
        AppColors.green700,
      );
      expect(_colorOf(tester, find.text('المخزون')), AppColors.grey950);
    },
  );

  testWidgets(
    'a danger tonal button and an untoned one draw icon and label alike',
    (tester) async {
      await tester.pumpWidget(
        testApp(
          Column(
            children: [
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                tone: AppTone.danger,
                icon: AppIcons.close,
                onPressed: () {},
                child: const Text('حذف'),
              ),
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                icon: AppIcons.add,
                onPressed: () {},
                child: const Text('إضافة'),
              ),
            ],
          ),
        ),
      );

      expect(_colorOf(tester, find.byIcon(AppIcons.close)), AppColors.red700);
      expect(_colorOf(tester, find.text('حذف')), AppColors.red700);
      expect(
        _colorOf(tester, find.byIcon(AppIcons.add)),
        _colorOf(tester, find.text('إضافة')),
      );
    },
  );

  testWidgets(
    'a disabled success tonal button keeps the theme\'s disabled colours',
    (tester) async {
      await tester.pumpWidget(
        testApp(
          const Column(
            children: [
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                tone: AppTone.success,
                icon: AppIcons.spreadsheet,
                onPressed: null,
                child: Text('المخزون'),
              ),
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                icon: AppIcons.add,
                onPressed: null,
                child: Text('النواقص'),
              ),
            ],
          ),
        ),
      );

      final icon = _colorOf(tester, find.byIcon(AppIcons.spreadsheet));
      expect(icon, isNot(AppColors.green700));
      expect(icon, _colorOf(tester, find.byIcon(AppIcons.add)));
      expect(
        _colorOf(tester, find.text('المخزون')),
        _colorOf(tester, find.text('النواقص')),
      );
    },
  );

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

    expect(_colorOf(tester, find.text('إلغاء')), AppColors.grey500);
    expect(_colorOf(tester, find.byIcon(AppIcons.close)), AppColors.grey500);
    expect(_colorOf(tester, find.text('إضافة صنف')), AppColors.blue700);
    expect(_colorOf(tester, find.text('حذف')), AppColors.grey950);
  });
}
