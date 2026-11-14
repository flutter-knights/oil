import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/debt_invoice.dart';
import 'package:oil/features/debts/view/widgets/deferred_invoice_card.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

final _partlyPaid = sampleDebtInvoice(
  latest: (amount: const Money.pounds(200), paidAt: DateTime(2026, 9, 15, 11)),
);
final _unpaid = sampleDebtInvoice(
  id: 1057,
  createdAt: DateTime(2026, 9, 20, 10),
  plate: 'ط م ر 441',
  total: const Money.pounds(1000),
  paid: Money.zero,
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget card(
    DebtInvoice invoice, {
    VoidCallback? onTap,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 288,
      child: DeferredInvoiceCard(
        invoice: invoice,
        today: sampleToday,
        onTap: onTap ?? () {},
      ),
    ),
    locale: locale,
    textScale: textScale,
  );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  LinearProgressIndicator bar(WidgetTester tester) =>
      tester.widget(find.byType(LinearProgressIndicator));

  testWidgets(
    'shows the number, the sale date, the plate, the amounts and the latest payment',
    (tester) async {
      await tester.pumpWidget(card(_partlyPaid));

      expect(find.text('فاتورة 1042'), findsOneWidget);
      expect(find.text('12 سبتمبر 2026'), findsOneWidget);
      expect(find.text('لوحة \u2068س ب ع 2190\u2069'), findsOneWidget);
      expect(find.text('الإجمالي'), findsOneWidget);
      expect(find.text('500'), findsOneWidget);
      expect(find.text('المدفوع'), findsOneWidget);
      expect(colorOf(tester, '200'), AppTone.success.colors.color);
      expect(find.text('المتبقي'), findsOneWidget);
      expect(colorOf(tester, '300'), AppTone.danger.colors.color);
      expect(find.text('دفعة 200 ج.م · 15 سبتمبر'), findsOneWidget);
      expect(find.byIcon(AppIcons.forward), findsNothing);
    },
  );

  testWidgets('an old debt is badged as one and shows no blank plate', (
    tester,
  ) async {
    await tester.pumpWidget(
      card(sampleDebtInvoice(plate: '', isOpening: true)),
    );

    expect(find.text('مديونية قديمة'), findsOneWidget);
    expect(find.textContaining('لوحة'), findsNothing);
  });

  testWidgets('the bar fills to the paid share in green, unread', (
    tester,
  ) async {
    await tester.pumpWidget(card(_partlyPaid));

    expect(bar(tester).value, 0.4);
    expect(bar(tester).minHeight, 6);
    expect(bar(tester).color, AppTone.success.colors.color);
    expect(
      find.ancestor(
        of: find.byType(LinearProgressIndicator),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
  });

  testWidgets('an unpaid invoice has an empty bar and no payment yet', (
    tester,
  ) async {
    await tester.pumpWidget(card(_unpaid));

    expect(find.text('فاتورة 1057'), findsOneWidget);
    expect(find.text('20 سبتمبر 2026'), findsOneWidget);
    expect(find.text('1,000'), findsNWidgets(2));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('لسه مفيش دفعات'), findsOneWidget);
    expect(bar(tester).value, 0);
  });

  testWidgets('a payment made today reads «النهارده»', (tester) async {
    await tester.pumpWidget(
      card(
        sampleDebtInvoice(
          id: 1057,
          total: const Money.pounds(1000),
          paid: const Money.pounds(700),
          latest: (
            amount: const Money.pounds(700),
            paidAt: DateTime(2026, 9, 25, 14, 5),
          ),
        ),
      ),
    );

    expect(find.text('دفعة 700 ج.م · النهارده'), findsOneWidget);
  });

  testWidgets('the whole card is one button that opens the invoice', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(card(_partlyPaid, onTap: () => taps++));

    await tester.tap(find.text('دفعة 200 ج.م · 15 سبتمبر'));

    expect(taps, 1);
    expect(
      tester.getSemantics(find.text('فاتورة 1042')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await expectMeetsGuidelines(tester);
    handle.dispose();
  });

  testWidgets('reads in English', (tester) async {
    await tester.pumpWidget(card(_partlyPaid, locale: AppLocales.english));

    expect(find.text('Invoice 1042'), findsOneWidget);
    expect(find.text('12 September 2026'), findsOneWidget);
    expect(find.text('Plate \u2068س ب ع 2190\u2069'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('Paid 200 EGP · 15 September'), findsOneWidget);
  });

  testWidgets(
    'a long plate drops under the title at 320 wide and 1.3x text, not over it',
    (tester) async {
      await tester.pumpWidget(card(_partlyPaid));
      final width = tester.getSize(find.text('فاتورة 1042')).width;

      await tester.pumpWidget(
        card(
          sampleDebtInvoice(plate: 'ملاكي القاهرة س ب ع 2190 رقم'),
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.text('فاتورة 1042')).width,
        greaterThanOrEqualTo(width),
      );
    },
  );

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      await tester.pumpWidget(
        card(
          sampleDebtInvoice(
            id: 104257,
            total: const Money.pounds(123450),
            paid: const Money.pounds(45000),
            latest: (
              amount: const Money.pounds(45000),
              paidAt: DateTime(2026, 9, 15, 11),
            ),
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
