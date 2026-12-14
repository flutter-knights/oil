import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../sales/model/invoice.dart';
import '../../../sales/view/invoice/pdf_parts.dart';
import '../../../settings/model/shop_settings.dart';
import '../../model/payment.dart';
import '../../model/statement.dart';

Future<Uint8List> buildStatementPdf(
  Statement statement,
  List<Invoice> invoices,
  AppLocalizations ar, {
  required bool full,
  String? plate,
  required DateTime today,
  required ShopSettings? shop,
}) async {
  final doc = await pdfDocument();
  final title = statementPdfTitle(ar, full: full, plate: plate);
  final totals = statementTotals(invoices);
  pdfPage(
    doc,
    ar: ar,
    laterHeader: pw.Row(
      children: [
        pdfPiece(title, size: 9, color: pdfMuted),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4),
          child: pdfPiece('·', size: 9, color: pdfMuted),
        ),
        pdfPiece(statement.customer.name, size: 9, color: pdfMuted),
      ],
    ),
    build: (context) => [
      pdfShopHeader(ar, shop),
      pdfRule(),
      pdfPiece(title, size: 16, bold: true),
      pw.SizedBox(height: 10),
      pdfPair(
        pdfField(ar.invoiceCustomer, statement.customer.name),
        pdfField(ar.invoiceDate, AppFormat.numericDate(today), end: true),
      ),
      pw.SizedBox(height: 16),
      if (invoices.any((invoice) => !invoice.isOpening)) pdfBand(ar),
      for (final invoice in invoices) ...[
        ...switch (printedLines(invoice.lines)) {
          [final first, ...final rest] => [
            pdfInseparable([_heading(ar, invoice), pdfLineRow(ar, first)]),
            for (final printed in rest)
              pdfInseparable([
                pw.Divider(height: 0.5, thickness: 0.5, color: pdfHairline),
                pdfLineRow(ar, printed),
              ]),
          ],
          _ => [
            pdfInseparable([_heading(ar, invoice)]),
          ],
        },
        pdfInseparable([
          pw.Divider(height: 8, thickness: 0.5, color: pdfHairline),
          pdfTotalRow(ar, ar.total, invoice.total, color: pdfInk, size: 10),
          pdfTotalRow(
            ar,
            ar.invoicePaid,
            invoice.paid,
            color: pdfPaid,
            size: 10,
          ),
          pdfTotalRow(
            ar,
            ar.newSaleRemaining,
            invoice.remaining,
            color: pdfOwed,
            size: 10,
          ),
          pw.SizedBox(height: 8),
        ]),
      ],
      if (full && statement.paymentsOldestFirst.isNotEmpty)
        ..._payments(ar, statement),
      pdfInseparable([
        pdfRule(),
        if (full) ...[
          pdfTotalRow(
            ar,
            ar.statementTotalInvoices,
            totals.invoices,
            color: pdfInk,
          ),
          pdfTotalRow(ar, ar.statementTotalPaid, totals.paid, color: pdfPaid),
        ],
        pdfTotalRow(
          ar,
          ar.statementTotalRemaining,
          totals.remaining,
          color: pdfOwed,
          bold: true,
        ),
      ]),
    ],
  );
  return doc.save();
}

String statementPdfTitle(
  AppLocalizations ar, {
  required bool full,
  String? plate,
}) => plate != null
    ? ar.statementPlateTitle(plate)
    : full
    ? ar.statementTitle
    : ar.openInvoicesHeader;

({Money invoices, Money paid, Money remaining}) statementTotals(
  List<Invoice> invoices,
) => (
  invoices: invoices.fold(Money.zero, (sum, invoice) => sum + invoice.total),
  paid: invoices.fold(Money.zero, (sum, invoice) => sum + invoice.paid),
  remaining: invoices.fold(
    Money.zero,
    (sum, invoice) => sum + invoice.remaining,
  ),
);

pw.Widget _heading(AppLocalizations ar, Invoice invoice) {
  final plate = invoice.plate;
  return pw.Row(
    children: [
      pdfPiece(ar.invoiceTitle(invoice.id), bold: true),
      pw.SizedBox(width: 8),
      pdfPiece(
        AppFormat.numericDate(invoice.createdAt),
        size: 9,
        color: pdfMuted,
      ),
      if (invoice.isOpening) ...[
        pw.SizedBox(width: 8),
        pdfPiece(ar.openingDebt, size: 9, color: pdfMuted),
      ],
      if (plate != null) ...[
        pw.SizedBox(width: 8),
        pdfPiece(ar.plateLabel(plate), size: 9, color: pdfMuted),
      ],
      if (invoice.remaining.isZero) ...[
        pw.Spacer(),
        pdfPiece(ar.saleBadgePaidOff, size: 9, color: pdfPaid),
      ],
    ],
  );
}

List<pw.Widget> _payments(AppLocalizations ar, Statement statement) {
  final payments = statement.paymentsOldestFirst;
  pw.Widget row(Payment payment) => pdfTotalRow(
    ar,
    AppFormat.numericDate(payment.createdAt),
    payment.amount,
    color: pdfInk,
    size: 10,
  );
  return [
    pdfInseparable([
      pw.SizedBox(height: 8),
      pdfPiece(ar.paymentsHeader, bold: true, size: 12),
      row(payments.first),
    ]),
    for (final payment in payments.skip(1)) row(payment),
  ];
}
