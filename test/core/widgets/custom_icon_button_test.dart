import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_icon_button.dart';

import '../../support/pump_app.dart';

Finder _surface() => find
    .descendant(of: find.byType(IconButton), matching: find.byType(Material))
    .first;

Color? _glyphColor(WidgetTester tester) => tester
    .widget<RichText>(
      find.descendant(of: find.byType(Icon), matching: find.byType(RichText)),
    )
    .text
    .style!
    .color;

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('fires and carries its tooltip', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CustomIconButton(
              icon: AppIcons.phone,
              tooltip: 'اتصال',
              onTap: () => taps++,
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.byTooltip('اتصال'));
        expect(taps, 1);
      });

      testWidgets('every style is accessible', (tester) async {
        await tester.pumpWidget(
          testApp(
            Wrap(
              spacing: 8,
              children: [
                for (final style in CustomIconButtonStyle.values)
                  CustomIconButton(
                    icon: AppIcons.phone,
                    tooltip: style.name,
                    style: style,
                    onTap: () {},
                  ),
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('the hit area is 48 whatever the visual size', (tester) async {
    for (final size in [28.0, 34.0, 36.0]) {
      await tester.pumpWidget(
        testApp(
          CustomIconButton(
            icon: AppIcons.add,
            tooltip: 'add',
            size: size,
            onTap: () {},
          ),
        ),
      );

      expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));
      expect(tester.getSize(_surface()), Size.square(size));
    }
  });

  testWidgets('soft uses the tone container', (tester) async {
    await tester.pumpWidget(
      testApp(
        CustomIconButton(icon: AppIcons.phone, tooltip: 'اتصال', onTap: () {}),
      ),
    );

    expect(tester.widget<Material>(_surface()).color, AppColors.blue100);
  });

  testWidgets('a null callback disables it', (tester) async {
    await tester.pumpWidget(
      testApp(
        const CustomIconButton(icon: AppIcons.add, tooltip: 'add', onTap: null),
      ),
    );

    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });

  for (final (style, fill) in [
    (CustomIconButtonStyle.soft, AppColors.blue100),
    (CustomIconButtonStyle.neutral, AppColors.grey050),
    (CustomIconButtonStyle.outlined, AppColors.white),
    (CustomIconButtonStyle.filled, AppColors.grey050),
  ]) {
    testWidgets(
      'a disabled ${style.name} tile keeps its fill and greys its icon',
      (tester) async {
        await tester.pumpWidget(
          testApp(
            CustomIconButton(
              icon: AppIcons.forward,
              tooltip: 'next',
              style: style,
              onTap: null,
            ),
          ),
        );

        expect(tester.widget<Material>(_surface()).color, fill);
        expect(_glyphColor(tester), AppColors.grey400);
      },
    );
  }

  testWidgets('an outlined tone colours the icon and keeps the white tile', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        CustomIconButton(
          icon: AppIcons.edit,
          tooltip: 'تعديل',
          style: CustomIconButtonStyle.outlined,
          tone: AppTone.info,
          onTap: () {},
        ),
      ),
    );

    expect(_glyphColor(tester), AppColors.blue700);
    expect(tester.widget<Material>(_surface()).color, AppColors.white);
  });

  testWidgets('an untoned outlined icon stays dark', (tester) async {
    await tester.pumpWidget(
      testApp(
        CustomIconButton(
          icon: AppIcons.edit,
          tooltip: 'تعديل',
          style: CustomIconButtonStyle.outlined,
          onTap: () {},
        ),
      ),
    );

    expect(_glyphColor(tester), AppColors.grey950);
  });
}
