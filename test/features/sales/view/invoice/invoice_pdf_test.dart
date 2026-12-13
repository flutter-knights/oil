import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/view/invoice/invoice_pdf.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/pdf.dart';
import '../../../../support/sales.dart';
import '../../../../support/settings.dart';

const _a5 = '/MediaBox[0 0 419.52756 595.27559]';
const _green700 = '0.08235 0.50196 0.23922 rg';
const _red700 = '0.76863 0.12549 0.12549 rg';
const _grey500 = '0.41961 0.44706 0.50196 rg';
const _grey050 = '0.96078 0.96863 0.98039 rg';
const _totalSize = ' 14 Tf';

List<InvoiceLine> _distinctLines(int count) => [
  for (var id = 1; id <= count; id++) sampleInvoiceLine(productId: id),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ar = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  Future<({List<String> pages, List<String> streams, String drawing})> render(
    Invoice invoice, {
    ShopSettings? shop,
    bool withBalance = false,
  }) async {
    final pdf = await buildInvoicePdf(
      invoice,
      ar,
      shop: shop,
      withBalance: withBalance,
    );
    final text = latin1.decode(pdf);
    expect(text, startsWith('%PDF-'));
    final streams = pdfStreams(pdf);
    return (
      pages: [
        for (final box in RegExp(r'/MediaBox\[[^\]]*\]').allMatches(text))
          box[0]!,
      ],
      streams: streams,
      drawing: streams.join('\n'),
    );
  }

  test('the header prints the shop and only the contact it has', () async {
    final both = await render(sampleInvoice(), shop: sampleSettings());
    final phone = await render(
      sampleInvoice(),
      shop: sampleSettings(shopAddress: null),
    );
    final address = await render(
      sampleInvoice(),
      shop: sampleSettings(shopPhone: null),
    );
    final neither = await render(
      sampleInvoice(),
      shop: sampleSettings(shopPhone: null, shopAddress: null),
    );
    final fallback = await render(sampleInvoice());

    for (final pdf in [both, phone, address, neither, fallback]) {
      expect(pdf.pages, [_a5]);
    }
    expect(
      pdfTextCount(phone.drawing),
      greaterThan(pdfTextCount(neither.drawing)),
    );
    expect(
      pdfTextCount(address.drawing),
      greaterThan(pdfTextCount(neither.drawing)),
    );
    expect(
      pdfTextCount(both.drawing),
      pdfTextCount(phone.drawing) +
          pdfTextCount(address.drawing) -
          pdfTextCount(neither.drawing) +
          1,
    );
    expect(neither.drawing, isNot(fallback.drawing));
  });

  test('a shop with neither contact draws only its name', () async {
    final neither = await render(
      sampleInvoice(),
      shop: sampleSettings(
        shopName: ar.appTitle,
        shopPhone: null,
        shopAddress: null,
      ),
    );
    final fallback = await render(sampleInvoice());

    expect(neither.drawing, fallback.drawing);
  });

  test('a shop name that wraps centres every line', () async {
    double middle(List<double> xs) {
      final sorted = [...xs]..sort();
      return (sorted.first + sorted.last) / 2;
    }

    for (final word in ['زيت', 'Oil']) {
      final pdf = await render(
        sampleInvoice(),
        shop: sampleSettings(shopName: List.filled(14, word).join(' ')),
      );
      final lines = <String, List<double>>{};
      for (final drawn in RegExp(
        r' 20 Tf 0 Tc (\S+) (\S+) Td',
      ).allMatches(pdf.drawing)) {
        lines.putIfAbsent(drawn[2]!, () => []).add(double.parse(drawn[1]!));
      }

      expect(lines, hasLength(2), reason: word);
      final [first, second] = lines.values.toList();
      expect(first.length, isNot(second.length), reason: word);
      expect(middle(second), closeTo(middle(first), 0.01), reason: word);
    }
  });

  test('a cash invoice is one A5 page that draws only the total', () async {
    final pdf = await render(
      sampleInvoice(isDebt: false, plate: null, paid: Money.zero),
    );

    expect(pdf.pages, [_a5]);
    expect(pdf.drawing, contains(_totalSize));
    expect(pdf.drawing, isNot(contains(_green700)));
    expect(pdf.drawing, isNot(contains(_red700)));
  });

  test(
    'a آجل invoice with nothing paid still draws المدفوع and الباقي آجل',
    () async {
      final pdf = await render(sampleInvoice(isDebt: true, paid: Money.zero));

      expect(pdf.pages, [_a5]);
      expect(pdf.drawing, contains(_totalSize));
      expect(pdf.drawing, contains(_green700));
      expect(pdf.drawing, contains(_red700));
    },
  );

  test(
    'a voided آجل invoice is marked «ملغاة» and draws only the total',
    () async {
      final voided = await render(sampleInvoice(isVoided: true));
      final cash = await render(sampleInvoice(isDebt: false));

      expect(voided.pages, [_a5]);
      expect(voided.drawing, isNot(contains(_green700)));
      expect(voided.drawing, contains(_red700));
      expect(cash.drawing, isNot(contains(_red700)));
      expect(pdfTextCount(voided.drawing), pdfTextCount(cash.drawing) + 1);
    },
  );

  test(
    'with the balance, a customer owing on other invoices gets the balance row',
    () async {
      final owing = sampleInvoice(owed: const Money.pounds(5000));
      final plain = await render(owing);
      final balanced = await render(owing, withBalance: true);

      expect(balanced.pages, [_a5]);
      expect(
        pdfTextCount(balanced.drawing),
        greaterThan(pdfTextCount(plain.drawing)),
      );
    },
  );

  test('with the balance, nothing owed elsewhere adds nothing', () async {
    final plain = await render(sampleInvoice());
    final balanced = await render(sampleInvoice(), withBalance: true);

    expect(pdfTextCount(balanced.drawing), pdfTextCount(plain.drawing));
  });

  test('identical lines print as one row', () async {
    InvoiceLine oil(int productId, int qty) => sampleInvoiceLine(
      productId: productId,
      unit: LineUnit.liter,
      qty: qty,
      unitPrice: const Money.pounds(215),
    );
    for (final withBalance in [false, true]) {
      Future<int> texts(List<InvoiceLine> lines) async {
        final pdf = await render(
          sampleInvoice(lines: lines, owed: const Money.pounds(9000)),
          withBalance: withBalance,
        );
        return pdfTextCount(pdf.drawing);
      }

      final split = await texts([oil(1, 7000), oil(1, 500)]);
      final merged = await texts([oil(1, 7500)]);
      final different = await texts([oil(1, 7000), oil(2, 500)]);

      expect(split, merged);
      expect(split, lessThan(different));
    }
  });

  test('a long invoice runs onto more A5 pages and draws its totals', () async {
    final pdf = await render(
      sampleInvoice(isDebt: true, lines: _distinctLines(30)),
    );

    expect(pdf.pages.length, greaterThan(1));
    expect(pdf.pages, everyElement(_a5));
    expect(pdf.drawing, contains(_green700));
    expect(pdf.drawing, contains(_red700));
    final continued = pdf.streams.where((s) => s.contains(' Tf')).skip(1);
    expect(continued, isNotEmpty);
    expect(continued, everyElement(contains(_grey500)));
    expect(continued, everyElement(contains(_grey050)));
  });

  for (final count in [7, 8]) {
    test('$count آجل lines keep the three totals on one page', () async {
      final pdf = await render(
        sampleInvoice(isDebt: true, lines: _distinctLines(count)),
      );

      expect(pdf.pages.length, greaterThan(1));
      final owed = pdf.streams.where((s) => s.contains(_red700));
      expect(owed, hasLength(1));
      expect(owed.single, contains(_green700));
      expect(owed.single, contains(_totalSize));
    });
  }
}
