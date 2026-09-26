import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/details_screen_scaffold.dart';

import '../../support/pump_app.dart';

String _backTooltip(WidgetTester tester) => MaterialLocalizations.of(
  tester.element(find.byType(DetailsScreenScaffold).last),
).backButtonTooltip;

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('a root screen has no back button', (tester) async {
        await tester.pumpWidget(
          testApp(
            const DetailsScreenScaffold(title: 'المبيعات', body: SizedBox()),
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
          testApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DetailsScreenScaffold(
                      title: 'بيع جديد',
                      subtitle: 'PDF · A5',
                      body: SizedBox(),
                    ),
                  ),
                ),
                child: const Text('افتح'),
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
            const DetailsScreenScaffold(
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
}
