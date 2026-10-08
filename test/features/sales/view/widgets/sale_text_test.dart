import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/view/widgets/sale_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/sales.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  final cash = sampleSummary(
    id: 1064,
    total: const Money.pounds(950),
    lineCount: 1,
  );
  final debt = sampleSummary(id: 1062, isDebt: true, plate: 'ن ص ق 7310');
  final partial = sampleSummary(
    isDebt: true,
    plate: 'ن ص ق 7310',
    paid: const Money.pounds(1000),
  );

  test('the badge follows how the invoice was paid', () {
    expect(
      [cash.badge, debt.badge, partial.badge],
      [SaleBadge.cash, SaleBadge.debt, SaleBadge.partial],
    );
    expect(
      [cash.badgeLabel(ar), debt.badgeLabel(ar), partial.badgeLabel(ar)],
      ['كاش', 'آجل', 'آجل جزئي'],
    );
    expect(
      [cash.badgeLabel(en), debt.badgeLabel(en), partial.badgeLabel(en)],
      ['Cash', 'Deferred', 'Part paid'],
    );
  });

  test('the subtitle carries the invoice number without # and the time', () {
    expect(partial.subtitle(ar, 'ar'), 'فاتورة 1065 · 3:40 م');
    expect(partial.subtitle(en, 'en'), 'Invoice 1065 · 3:40 PM');
    expect(
      sampleSummary(
        createdAt: DateTime(2026, 9, 25, 11, 10),
      ).subtitle(ar, 'ar'),
      'فاتورة 1065 · 11:10 ص',
    );
  });

  test('only a part-paid invoice has a paid line', () {
    expect(partial.paidLine(ar), 'مدفوع 1,000 · باقي 2,090');
    expect(partial.paidLine(en), 'Paid 1,000 · 2,090 left');
    expect(cash.paidLine(ar), isNull);
    expect(debt.paidLine(ar), isNull);
  });

  test('the line count takes the Arabic plural forms', () {
    String lines(int count) => sampleSummary(lineCount: count).linesLabel(ar);

    expect(lines(1), 'صنف واحد');
    expect(lines(2), 'صنفين');
    expect(lines(3), '3 أصناف');
    expect(lines(11), '11 صنف');
    expect(sampleSummary(lineCount: 1).linesLabel(en), '1 item');
    expect(sampleSummary().linesLabel(en), '2 items');
  });
}
