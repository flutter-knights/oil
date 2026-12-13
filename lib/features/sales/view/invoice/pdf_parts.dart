import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/assets_dir.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../settings/model/shop_settings.dart';
import '../../model/invoice.dart';
import 'invoice_text.dart';
import 'pdf_text.dart';

final _pageFormat = PdfPageFormat.a5.copyWith(
  marginTop: PdfPageFormat.cm,
  marginBottom: PdfPageFormat.cm,
  marginLeft: PdfPageFormat.cm,
  marginRight: PdfPageFormat.cm,
);
final pdfInk = PdfColor.fromInt(AppColors.grey950.toARGB32());
final pdfMuted = PdfColor.fromInt(AppColors.grey500.toARGB32());
final pdfHairline = PdfColor.fromInt(AppColors.grey200.toARGB32());
final _band = PdfColor.fromInt(AppColors.grey050.toARGB32());
final pdfPaid = PdfColor.fromInt(AppColors.green700.toARGB32());
final pdfOwed = PdfColor.fromInt(AppColors.red700.toARGB32());
final _arabic = RegExp('[؀-ۿ]');
const _numberWidth = 60.0;
const _cellPadding = pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7);

Future<pw.Document> pdfDocument() async => pw.Document(
  theme: pw.ThemeData.withFont(
    base: await _cairo('Regular'),
    bold: await _cairo('Bold'),
  ),
);

void pdfPage(
  pw.Document doc, {
  required AppLocalizations ar,
  required pw.Widget laterHeader,
  required List<pw.Widget> Function(pw.Context) build,
}) {
  doc.addPage(
    pw.MultiPage(
      pageFormat: _pageFormat,
      textDirection: pw.TextDirection.rtl,
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 8),
                  child: laterHeader,
                ),
                pdfBand(ar),
              ],
            ),
      footer: (context) => context.pageNumber == context.pagesCount
          ? pw.Center(
              child: pdfPiece(ar.invoiceThanks, size: 9, color: pdfMuted),
            )
          : pw.SizedBox(),
      build: build,
    ),
  );
}

Future<pw.Font> _cairo(String weight) async =>
    pw.Font.ttf(await rootBundle.load(AssetsDir.fontsDir('Cairo-$weight'.ttf)));

pw.Widget pdfShopHeader(AppLocalizations ar, ShopSettings? shop) {
  final phone = shop?.shopPhone;
  final address = shop?.shopAddress;
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Center(
        child: pdfPiece(
          shop?.shopName ?? ar.appTitle,
          size: 20,
          bold: true,
          align: pw.TextAlign.center,
        ),
      ),
      if (phone != null || address != null)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (phone != null) pdfPiece(phone, size: 9, color: pdfMuted),
              if (phone != null && address != null)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                  child: pdfPiece('·', size: 9, color: pdfMuted),
                ),
              if (address != null)
                pw.Flexible(child: pdfPiece(address, size: 9, color: pdfMuted)),
            ],
          ),
        ),
    ],
  );
}

pw.Widget pdfPiece(
  String text, {
  double size = 10,
  bool bold = false,
  PdfColor? color,
  pw.TextAlign? align,
}) {
  final latin = !_arabic.hasMatch(text);
  return pw.Text(
    pdfText(text),
    textDirection: latin ? pw.TextDirection.ltr : null,
    textAlign: align ?? (latin ? pw.TextAlign.right : null),
    style: pw.TextStyle(
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color ?? pdfInk,
    ),
  );
}

pw.Widget pdfInseparable(List<pw.Widget> children) => pw.Inseparable(
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: children,
  ),
);

pw.Widget pdfRule() =>
    pw.Divider(height: 24, thickness: 0.75, color: pdfHairline);

pw.Widget pdfPair(pw.Widget start, pw.Widget? end) => pw.Row(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Expanded(child: start),
    if (end != null) pw.Expanded(child: end),
  ],
);

pw.Widget pdfField(String label, String value, {bool end = false}) => pw.Column(
  crossAxisAlignment: end
      ? pw.CrossAxisAlignment.end
      : pw.CrossAxisAlignment.start,
  children: [
    pdfPiece(label, size: 9, color: pdfMuted),
    pdfPiece(value, size: 12),
  ],
);

pw.Widget pdfBand(AppLocalizations ar) => pw.Container(
  color: _band,
  padding: _cellPadding,
  child: _columns(_head(ar.saleLineProduct), [
    _head(ar.saleLineQuantity),
    _head(ar.invoicePrice),
    _head(ar.total),
  ]),
);

pw.Widget _head(String label) =>
    pdfPiece(label, size: 9, bold: true, color: pdfMuted);

pw.Widget _columns(pw.Widget item, List<pw.Widget> numbers) => pw.Row(
  children: [
    pw.Expanded(child: item),
    for (final number in numbers)
      pw.SizedBox(
        width: _numberWidth,
        child: pw.Center(child: number),
      ),
  ],
);

pw.Widget pdfLineRow(AppLocalizations ar, PrintedLine printed) {
  final line = printed.line;
  final size = invoiceLineSize(ar, line);
  return pw.Padding(
    padding: _cellPadding,
    child: _columns(
      pw.Row(
        children: [
          pw.Flexible(child: pdfPiece(invoiceLineName(line))),
          if (size.isNotEmpty) ...[
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 4),
              child: pdfPiece('—'),
            ),
            pdfPiece(size),
          ],
        ],
      ),
      [
        pdfPiece(invoiceLineQuantity(ar, line)),
        pdfPiece(invoiceAmount(line.unitPrice)),
        pdfPiece(invoiceAmount(printed.total)),
      ],
    ),
  );
}

pw.Widget pdfTotalRow(
  AppLocalizations ar,
  String label,
  Money amount, {
  required PdfColor color,
  bool bold = false,
  double? size,
}) {
  final resolved = size ?? (bold ? 14 : 12);
  pw.Widget piece(String text) =>
      pdfPiece(text, size: resolved, bold: bold, color: color);
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        piece(label),
        pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            piece(invoiceAmount(amount)),
            pw.SizedBox(width: 4),
            piece(ar.currencySymbol),
          ],
        ),
      ],
    ),
  );
}
