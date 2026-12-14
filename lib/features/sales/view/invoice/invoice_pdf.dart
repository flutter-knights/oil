import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../settings/model/shop_settings.dart';
import '../../model/invoice.dart';
import 'pdf_parts.dart';

Future<Uint8List> buildInvoicePdf(
  Invoice invoice,
  AppLocalizations ar, {
  required ShopSettings? shop,
  bool withBalance = false,
}) async {
  final doc = await pdfDocument();
  final plate = invoice.plate;
  pdfPage(
    doc,
    ar: ar,
    laterHeader: pdfPiece(
      ar.invoiceTitle(invoice.id),
      size: 9,
      color: pdfMuted,
    ),
    build: (context) => [
      pdfShopHeader(ar, shop),
      pdfRule(),
      pdfPair(
        pdfField(ar.invoiceNumber, '${invoice.id}'),
        pdfField(
          ar.invoiceDate,
          AppFormat.numericDate(invoice.createdAt),
          end: true,
        ),
      ),
      pw.SizedBox(height: 10),
      pdfPair(
        pdfField(ar.invoiceCustomer, invoice.customerName),
        plate == null ? null : pdfField(ar.newSalePlate, plate, end: true),
      ),
      if (invoice.isVoided) ...[
        pw.SizedBox(height: 10),
        pdfPiece(ar.voidedBadge, bold: true, size: 12, color: pdfOwed),
      ],
      pw.SizedBox(height: 16),
      if (invoice.isOpening)
        pdfPiece(ar.openingDebt, bold: true, size: 12)
      else
        pdfBand(ar),
      for (final (index, printed) in printedLines(invoice.lines).indexed)
        pdfInseparable([
          if (index > 0)
            pw.Divider(height: 0.5, thickness: 0.5, color: pdfHairline),
          pdfLineRow(ar, printed),
        ]),
      pdfInseparable([
        pdfRule(),
        pdfTotalRow(ar, ar.total, invoice.total, color: pdfInk, bold: true),
        if (invoice.isDebt && !invoice.isVoided) ...[
          pdfTotalRow(ar, ar.invoicePaid, invoice.paid, color: pdfPaid),
          pdfTotalRow(
            ar,
            ar.newSaleRemaining,
            invoice.remaining,
            color: pdfOwed,
          ),
        ],
        if (withBalance && invoice.owesOnOthers) ...[
          pdfRule(),
          pdfTotalRow(
            ar,
            ar.invoiceAccountTotal,
            invoice.owed,
            color: pdfOwed,
            bold: true,
          ),
        ],
      ]),
    ],
  );
  return doc.save();
}
