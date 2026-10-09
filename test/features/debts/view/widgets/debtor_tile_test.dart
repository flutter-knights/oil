import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/widgets/debtor_tile.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

final _mohamed = sampleStatement(
  customer: sampleCustomer(id: 3),
  open: [
    sampleDebtInvoice(
      id: 1065,
      plate: 'ن ص ق 7310',
      total: const Money.pounds(3090),
      paid: const Money.pounds(1000),
    ),
  ],
  payments: const [],
);

void main() {
  setUpAll(loadAppFonts);

  Widget tile(
    Statement statement, {
    VoidCallback? onTap,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 288,
      child: DebtorTile(statement: statement, onTap: onTap ?? () {}),
    ),
    locale: locale,
    textScale: textScale,
  );

  testWidgets(
    'a debtor with a phone shows it beside the open count, and what they owe in red',
    (tester) async {
      await tester.pumpWidget(tile(sampleStatement()));

      expect(find.text('أحمد سعيد'), findsOneWidget);
      expect(
        find.text('${AppFormat.isolate('01012345678')} · فاتورتين'),
        findsOneWidget,
      );
      expect(find.text('بدون تليفون'), findsNothing);
      expect(
        tester.widget<Text>(find.text('1,300')).style!.color,
        AppColors.red700,
      );
      expect(find.byIcon(AppIcons.forward), findsOneWidget);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('a debtor without a phone shows the badge and the count alone', (
    tester,
  ) async {
    await tester.pumpWidget(tile(_mohamed));

    expect(find.text('محمد فتحي'), findsOneWidget);
    expect(find.text('بدون تليفون'), findsOneWidget);
    expect(find.text('فاتورة واحدة'), findsOneWidget);
    expect(find.text('2,090'), findsOneWidget);
  });

  testWidgets('a tap opens the statement, as one button', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(tile(sampleStatement(), onTap: () => taps++));

    await tester.tap(find.text('أحمد سعيد'));

    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(DebtorTile)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        tile(
          sampleStatement(
            customer: sampleCustomer(
              id: 4,
              name: 'شركة النيل للنقل والتوريدات العامة',
            ),
            open: [
              sampleDebtInvoice(
                total: const Money.pounds(123450),
                paid: const Money.pounds(450),
              ),
            ],
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
