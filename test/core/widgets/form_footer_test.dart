import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/core/widgets/money_text.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets('a pair puts the primary first', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () {},
                primaryLabel: 'طباعة',
                onSecondary: () {},
                secondaryLabel: 'مشاركة',
              ),
            ),
            locale: locale,
          ),
        );

        final primary = tester.getCenter(find.text('طباعة')).dx;
        final secondary = tester.getCenter(find.text('مشاركة')).dx;
        expect(arabic ? primary > secondary : primary < secondary, isTrue);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('loading blocks both buttons', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () => taps++,
                primaryLabel: 'حفظ',
                onSecondary: () => taps++,
                secondaryLabel: 'إلغاء',
                isLoading: true,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(find.text('إلغاء'));
        await tester.tap(find.byType(CircularProgressIndicator));
        expect(taps, 0);
      });

      testWidgets('a leading summary sits at the start', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ وإصدار الفاتورة',
                leading: const Text('3,190'),
              ),
            ),
            locale: locale,
          ),
        );

        final summary = tester.getCenter(find.text('3,190')).dx;
        final button = tester.getCenter(find.text('حفظ وإصدار الفاتورة')).dx;
        expect(arabic ? summary > button : summary < button, isTrue);
      });

      testWidgets('a caption sits above the primary, aligned with its end', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ الفاتورة',
                leading: const Text('3,090'),
                caption: const Text('وفّر 100'),
              ),
            ),
            locale: locale,
          ),
        );

        final caption = tester.getRect(find.text('وفّر 100'));
        final button = tester.getRect(find.byType(CustomElevatedButton));
        expect(caption.bottom, lessThanOrEqualTo(button.top));
        expect(
          arabic ? caption.left : caption.right,
          moreOrLessEquals(arabic ? button.left : button.right),
        );
        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a wide summary scales down at 320 wide and 1.3x text', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 320,
          child: FormFooter(
            onPrimary: () {},
            primaryLabel: 'حفظ وإصدار الفاتورة',
            leading: const MoneyText(Money.pounds(1234567), size: MoneySize.lg),
            caption: const Text('وفّر 100 ج.م'),
          ),
        ),
        textScale: 1.3,
      ),
    );

    expect(tester.takeException(), isNull);
  });

  Color primaryFill(WidgetTester tester) => tester
      .firstWidget<Material>(
        find.descendant(
          of: find.widgetWithText(FilledButton, 'واتساب'),
          matching: find.byType(Material),
        ),
      )
      .color!;

  Future<void> pumpPrimary(WidgetTester tester, {AppTone? tone}) =>
      tester.pumpWidget(
        testApp(
          SizedBox(
            width: 390,
            child: FormFooter(
              onPrimary: () {},
              primaryLabel: 'واتساب',
              primaryIcon: AppIcons.whatsapp,
              primaryTone: tone,
              onSecondary: () {},
              secondaryLabel: 'مشاركة',
            ),
          ),
        ),
      );

  testWidgets(
    'primaryTone fills the primary green with a white label and icon',
    (tester) async {
      await pumpPrimary(tester, tone: AppTone.success);

      final colors = AppTone.success.colors;
      expect(primaryFill(tester), colors.solid);
      expect(
        tester
            .renderObject<RenderParagraph>(find.text('واتساب'))
            .text
            .style!
            .color,
        colors.onSolid,
      );
      expect(
        IconTheme.of(tester.element(find.byIcon(AppIcons.whatsapp))).color,
        colors.onSolid,
      );
    },
  );

  testWidgets('without a tone the primary keeps the theme colour', (
    tester,
  ) async {
    await pumpPrimary(tester);

    expect(primaryFill(tester), lightColorScheme.primary);
    expect(primaryFill(tester), isNot(AppTone.success.colors.solid));
  });

  testWidgets('undecorated drops the bar', (tester) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 390,
          child: FormFooter(
            onPrimary: () {},
            primaryLabel: 'حفظ',
            decorated: false,
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(FormFooter),
        matching: find.byType(SafeArea),
      ),
      findsNothing,
    );
  });

  testWidgets('a summary keeps a bottom bar as tall as its content', (
    tester,
  ) async {
    Future<double> barHeight({Widget? leading}) async {
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: FormFooter(
              onPrimary: () {},
              primaryLabel: 'حفظ الفاتورة',
              leading: leading,
            ),
          ),
          framed: false,
        ),
      );
      return tester.getSize(find.byType(FormFooter)).height;
    }

    expect(
      await barHeight(
        leading: const MoneyText(Money.pounds(3090), size: MoneySize.lg),
      ),
      await barHeight(),
    );
  });
}
