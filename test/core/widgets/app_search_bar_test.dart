import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/app_search_bar.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets('reports a query once typing settles', (tester) async {
        final queries = <String>[];
        await tester.pumpWidget(
          testApp(
            SizedBox(width: 358, child: AppSearchBar(onChanged: queries.add)),
            locale: locale,
          ),
        );

        await tester.enterText(find.byType(TextField), 'أحمد');
        await tester.pump(const Duration(milliseconds: 399));
        expect(queries, isEmpty);
        await tester.pump(const Duration(milliseconds: 1));
        expect(queries, ['أحمد']);
      });

      testWidgets('clearing reports at once', (tester) async {
        final queries = <String>[];
        await tester.pumpWidget(
          testApp(
            SizedBox(width: 358, child: AppSearchBar(onChanged: queries.add)),
            locale: locale,
          ),
        );

        await tester.enterText(find.byType(TextField), 'x');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byTooltip(arabic ? 'مسح' : 'Clear'));
        await tester.pump();
        expect(queries, ['x', '']);
      });

      testWidgets('shows the localized hint and is accessible', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(width: 358, child: AppSearchBar()),
            locale: locale,
          ),
        );

        expect(find.text(arabic ? 'ابحث' : 'Search'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('Arabic-Indic digits reach the Cubit as ASCII', (tester) async {
    final queries = <String>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(width: 358, child: AppSearchBar(onChanged: queries.add)),
      ),
    );

    await tester.enterText(find.byType(TextField), 'فاتورة ١٠٤٢');
    await tester.pump(const Duration(milliseconds: 400));
    expect(queries, ['فاتورة 1042']);
  });
}
