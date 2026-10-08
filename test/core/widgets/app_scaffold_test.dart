import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/widgets/app_scaffold.dart';

import '../../support/pump_app.dart';

String _backTooltip(WidgetTester tester) => MaterialLocalizations.of(
  tester.element(find.byType(AppScaffold).last),
).backButtonTooltip;

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('a root screen has no back button', (tester) async {
        await tester.pumpWidget(
          testApp(
            const AppScaffold(title: 'المبيعات', body: SizedBox()),
            locale: locale,
            framed: false,
          ),
        );

        expect(find.text('المبيعات'), findsOneWidget);
        expect(find.byTooltip(_backTooltip(tester)), findsNothing);
        expect(tester.getSize(find.byType(AppBar)).height, 58);
      });

      testWidgets('a pushed screen has a labelled back button that pops', (
        tester,
      ) async {
        await tester.pumpWidget(
          launcherApp(
            (context) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AppScaffold(
                  title: 'بيع جديد',
                  subtitle: 'PDF · A5',
                  body: SizedBox(),
                ),
              ),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('افتح'));
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(AppBar)).height, 70);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.byTooltip(_backTooltip(tester)));
        await tester.pumpAndSettle();
        expect(find.text('بيع جديد'), findsNothing);
      });

      testWidgets('the bottom bar sits below the body', (tester) async {
        await tester.pumpWidget(
          testApp(
            const AppScaffold(
              title: 'منتج جديد',
              body: Text('body'),
              bottomBar: Text('footer'),
            ),
            locale: locale,
            framed: false,
          ),
        );

        expect(
          tester.getCenter(find.text('footer')).dy,
          greaterThan(tester.getCenter(find.text('body')).dy),
        );
      });
    });
  }

  testWidgets('the back button keeps its dark arrow on a white outlined tile', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcherApp(
        (context) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                const AppScaffold(title: 'بيع جديد', body: SizedBox()),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    final tile = tester.widget<Material>(
      find
          .descendant(
            of: find.widgetWithIcon(IconButton, AppIcons.back),
            matching: find.byType(Material),
          )
          .first,
    );
    final glyph = tester.widget<RichText>(
      find.descendant(
        of: find.byIcon(AppIcons.back),
        matching: find.byType(RichText),
      ),
    );
    expect(glyph.text.style!.color, AppColors.grey950);
    expect(tile.color, AppColors.white);
    expect((tile.shape! as OutlinedBorder).side.color, AppColors.grey400);
  });
}
