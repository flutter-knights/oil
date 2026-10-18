import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/home/view/widgets/top_debtors_card.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

Statement _owes(int id, String name, int pounds) => sampleStatement(
  customer: sampleCustomer(id: id, name: name),
  open: [
    sampleDebtInvoice(
      id: 1000 + id,
      total: Money.pounds(pounds),
      paid: Money.zero,
    ),
  ],
  payments: const [],
);

final _top = [
  _owes(1, 'كريم فؤاد', 5200),
  _owes(2, 'سامح لبيب', 3090),
  _owes(3, 'هالة منير', 1900),
];

void main() {
  setUpAll(loadAppFonts);

  Future<List<Statement>> pump(
    WidgetTester tester, {
    List<Statement>? debtors,
    Locale locale = AppLocales.arabic,
  }) async {
    final opened = <Statement>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: TopDebtorsCard(debtors: debtors ?? _top, onOpen: opened.add),
        ),
        locale: locale,
      ),
    );
    return opened;
  }

  testWidgets('the header names the top debtors, one row each by name', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('أكتر ناس عليهم فلوس'), findsOneWidget);
    expect(find.byType(AppListTile), findsNWidgets(3));
    for (final debtor in _top) {
      expect(find.text(debtor.customer.name), findsOneWidget);
    }
  });

  testWidgets('each row shows the remaining in danger, read through the row', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    expect(
      tester.getSemantics(find.widgetWithText(AppListTile, 'كريم فؤاد')).label,
      contains('5,200 جنيه'),
    );
    expect(
      tester.widget<Text>(find.text('5,200')).style!.color,
      AppTone.danger.colors.color,
    );
    handle.dispose();
  });

  testWidgets('a row has no badge and no subtitle', (tester) async {
    await pump(tester);

    expect(find.byType(CustomBadge), findsNothing);
    expect(
      tester.widget<AppListTile>(find.byType(AppListTile).first).subtitle,
      isNull,
    );
  });

  testWidgets('tapping a row opens that customer once', (tester) async {
    final opened = await pump(tester);

    await tester.tap(find.text('سامح لبيب'));

    expect(opened, [_top[1]]);
  });

  for (final (locale, header) in [
    (AppLocales.arabic, 'أكتر ناس عليهم فلوس'),
    (AppLocales.english, 'Who owes the most'),
  ]) {
    testWidgets(
      'holds at 320 wide and 1.3x text and meets the guidelines, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          testApp(
            TopDebtorsCard(debtors: _top, onOpen: (_) {}),
            locale: locale,
            textScale: 1.3,
          ),
        );

        expect(find.text(header), findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }
}
