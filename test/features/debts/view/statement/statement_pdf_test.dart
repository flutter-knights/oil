import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/statement/statement_pdf.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/debts.dart';
import '../../../../support/pdf.dart';
import '../../../../support/sales.dart';
import '../../../../support/settings.dart';

const _a5 = '/MediaBox[0 0 419.52756 595.27559]';
const _green700 = '0.08235 0.50196 0.23922 rg';
const _red700 = '0.76863 0.12549 0.12549 rg';
const _grey500 = '0.41961 0.44706 0.50196 rg';
const _grey050 = '0.96078 0.96863 0.98039 rg';
const _totalSize = ' 14 Tf';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ar = lookupAppLocalizations(const Locale('ar'));
  final today = DateTime(2026, 10, 18);

  setUpAll(() async {
    await initializeDateFormatting();
  });

  final openInvoices = [
    sampleInvoice(
      id: 1042,
      isDebt: true,
      total: const Money.pounds(500),
      paid: const Money.pounds(200),
      lines: [sampleInvoiceLine()],
    ),
    sampleInvoice(
      id: 1057,
      isDebt: true,
      total: const Money.pounds(1000),
      paid: Money.zero,
      lines: [sampleInvoiceLine()],
    ),
  ];

  Future<({List<String> pages, List<String> streams, String drawing})> render(
    List<Invoice> invoices, {
    required bool full,
    Statement? statement,
    required ShopSettings? shop,
  }) async {
    final pdf = await buildStatementPdf(
      statement ?? sampleStatement(),
      invoices,
      ar,
      full: full,
      today: today,
      shop: shop,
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

  test(
    'open mode draws the open invoices on A5 with coloured totals',
    () async {
      final pdf = await render(
        openInvoices,
        full: false,
        shop: sampleSettings(),
      );

      expect(pdf.pages, everyElement(_a5));
      expect(pdf.pages, isNotEmpty);
      expect(pdf.drawing, contains(_green700));
      expect(pdf.drawing, contains(_red700));
      expect(pdf.drawing, contains(_totalSize));
    },
  );

  test('full mode of the same statement draws more than open mode', () async {
    final statement = sampleStatement(
      paidOff: [sampleDebtInvoice(id: 1001, paid: const Money.pounds(500))],
    );
    final paidOff = sampleInvoice(
      id: 1001,
      isDebt: true,
      total: const Money.pounds(500),
      paid: const Money.pounds(500),
    );
    final open = await render(
      openInvoices,
      full: false,
      statement: statement,
      shop: sampleSettings(),
    );
    final whole = await render(
      [paidOff, ...openInvoices],
      full: true,
      statement: statement,
      shop: sampleSettings(),
    );

    expect(
      pdfTextCount(whole.drawing),
      greaterThan(pdfTextCount(open.drawing)),
    );
    expect(whole.drawing, contains(_green700));
  });

  test(
    'a long statement runs onto more A5 pages with the header and band on later ones',
    () async {
      final many = [
        sampleInvoice(
          id: 1042,
          isDebt: true,
          lines: [
            for (var id = 1; id <= 30; id++) sampleInvoiceLine(productId: id),
          ],
        ),
      ];

      final pdf = await render(many, full: false, shop: sampleSettings());

      expect(pdf.pages.length, greaterThan(1));
      expect(pdf.pages, everyElement(_a5));
      final continued = pdf.streams.where((s) => s.contains(' Tf')).skip(1);
      expect(continued, isNotEmpty);
      expect(continued, everyElement(contains(_grey500)));
      expect(continued, everyElement(contains(_grey050)));
      expect(pdf.streams.where((s) => s.contains(_totalSize)), hasLength(1));
    },
  );

  test('identical lines on an invoice print as one row', () async {
    Future<int> texts(List<InvoiceLine> lines) async {
      final pdf = await render(
        [sampleInvoice(id: 1042, isDebt: true, lines: lines)],
        full: false,
        shop: sampleSettings(),
      );
      return pdfTextCount(pdf.drawing);
    }

    final split = await texts([
      sampleInvoiceLine(qty: 1),
      sampleInvoiceLine(qty: 2),
    ]);
    final merged = await texts([sampleInvoiceLine(qty: 3)]);
    final different = await texts([
      sampleInvoiceLine(qty: 1),
      sampleInvoiceLine(productId: 2, qty: 2),
    ]);

    expect(split, merged);
    expect(split, lessThan(different));
  });

  test('a voided payment is left out of the full statement', () async {
    final withPayment = await render(
      openInvoices,
      full: true,
      shop: sampleSettings(),
    );
    final voidedOnly = await render(
      openInvoices,
      full: true,
      statement: sampleStatement(payments: [samplePayment(isVoided: true)]),
      shop: sampleSettings(),
    );
    final noPayments = await render(
      openInvoices,
      full: true,
      statement: sampleStatement(payments: const []),
      shop: sampleSettings(),
    );

    expect(pdfTextCount(voidedOnly.drawing), pdfTextCount(noPayments.drawing));
    expect(
      pdfTextCount(withPayment.drawing),
      greaterThan(pdfTextCount(voidedOnly.drawing)),
    );
  });

  test('no shop falls back to the app title', () async {
    final fallback = await render(openInvoices, full: false, shop: null);
    final named = await render(
      openInvoices,
      full: false,
      shop: sampleSettings(
        shopName: ar.appTitle,
        shopPhone: null,
        shopAddress: null,
      ),
    );

    expect(fallback.drawing, named.drawing);
  });

  test('the customer phone never reaches the page', () async {
    final withPhone = await render(
      openInvoices,
      full: false,
      statement: sampleStatement(
        customer: sampleCustomer(
          id: 12,
          name: 'أحمد سعيد',
          phone: '01012345678',
        ),
      ),
      shop: sampleSettings(),
    );
    final withoutPhone = await render(
      openInvoices,
      full: false,
      statement: sampleStatement(
        customer: sampleCustomer(id: 12, name: 'أحمد سعيد'),
      ),
      shop: sampleSettings(),
    );

    expect(withPhone.drawing, withoutPhone.drawing);
  });

  test('the closing totals sum the passed invoices and 07’s balance', () {
    final totals = statementTotals(openInvoices);

    expect(totals.invoices, const Money.pounds(1500));
    expect(totals.paid, const Money.pounds(200));
    expect(totals.remaining, const Money.pounds(1300));
    expect(totals.remaining, sampleStatement().remaining);
  });

  test('a paid-off invoice draws the «خالصة» badge in green', () async {
    final line = sampleInvoiceLine();
    final paidOff = await render(
      [
        sampleInvoice(
          id: 1001,
          isDebt: true,
          total: const Money.pounds(500),
          paid: const Money.pounds(500),
          lines: [line],
        ),
      ],
      full: false,
      statement: sampleStatement(payments: const []),
      shop: sampleSettings(),
    );
    final owing = await render(
      [
        sampleInvoice(
          id: 1001,
          isDebt: true,
          total: const Money.pounds(500),
          paid: const Money.pounds(200),
          lines: [line],
        ),
      ],
      full: false,
      statement: sampleStatement(payments: const []),
      shop: sampleSettings(),
    );
    int greens(String drawing) => drawing.split(_green700).length - 1;

    expect(pdfTextCount(paidOff.drawing), pdfTextCount(owing.drawing) + 1);
    expect(greens(paidOff.drawing), greens(owing.drawing) + 1);
  });
}
