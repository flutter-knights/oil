import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/view/invoice/invoice_pdf.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/pdf.dart';
import '../../../../support/sales.dart';

const _a5 = '/MediaBox[0 0 419.52756 595.27559]';
const _green700 = '0.08235 0.50196 0.23922 rg';
const _red700 = '0.76863 0.12549 0.12549 rg';
const _grey500 = '0.41961 0.44706 0.50196 rg';
const _grey050 = '0.96078 0.96863 0.98039 rg';
const _totalSize = ' 14 Tf';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ar = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  Future<({List<String> pages, List<String> streams, String drawing})> render(
    Invoice invoice,
  ) async {
    final pdf = await buildInvoicePdf(invoice, ar);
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

  test('a long invoice runs onto more A5 pages and draws its totals', () async {
    final pdf = await render(
      sampleInvoice(isDebt: true, lines: List.filled(30, sampleInvoiceLine())),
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
        sampleInvoice(
          isDebt: true,
          lines: List.filled(count, sampleInvoiceLine()),
        ),
      );

      expect(pdf.pages.length, greaterThan(1));
      final owed = pdf.streams.where((s) => s.contains(_red700));
      expect(owed, hasLength(1));
      expect(owed.single, contains(_green700));
      expect(owed.single, contains(_totalSize));
    });
  }
}
