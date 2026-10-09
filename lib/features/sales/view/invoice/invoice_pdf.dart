import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/assets_dir.dart';
import '../../../../core/utils/app_format.dart';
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
final _ink = PdfColor.fromInt(AppColors.grey950.toARGB32());
final _muted = PdfColor.fromInt(AppColors.grey500.toARGB32());
final _hairline = PdfColor.fromInt(AppColors.grey200.toARGB32());
final _band = PdfColor.fromInt(AppColors.grey050.toARGB32());
final _paid = PdfColor.fromInt(AppColors.green700.toARGB32());
final _owed = PdfColor.fromInt(AppColors.red700.toARGB32());
final _arabic = RegExp('[\u0600-\u06FF]');
const _numberWidth = 60.0;
const _cellPadding = pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7);

Future<Uint8List> buildInvoicePdf(
  Invoice invoice,
  AppLocalizations ar, {
  required ShopSettings? shop,
}) async {
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(
      base: await _cairo('Regular'),
      bold: await _cairo('Bold'),
    ),
  );
  final plate = invoice.plate;
  final phone = shop?.shopPhone;
  final address = shop?.shopAddress;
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
                  child: _text(
                    ar.invoiceTitle(invoice.id),
                    size: 9,
                    color: _muted,
                  ),
                ),
                _tableHead(ar),
              ],
            ),
      footer: (context) => context.pageNumber == context.pagesCount
          ? pw.Center(child: _text(ar.invoiceThanks, size: 9, color: _muted))
          : pw.SizedBox(),
      build: (context) => [
        pw.Center(
          child: _text(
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
                if (phone != null) _text(phone, size: 9, color: _muted),
                if (phone != null && address != null)
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                    child: _text('·', size: 9, color: _muted),
                  ),
                if (address != null)
                  pw.Flexible(child: _text(address, size: 9, color: _muted)),
              ],
            ),
          ),
        _rule(),
        _pair(
          _field(ar.invoiceNumber, '${invoice.id}'),
          _field(
            ar.invoiceDate,
            AppFormat.numericDate(invoice.createdAt),
            end: true,
          ),
        ),
        pw.SizedBox(height: 10),
        _pair(
          _field(ar.invoiceCustomer, invoice.customerName),
          plate == null ? null : _field(ar.newSalePlate, plate, end: true),
        ),
        pw.SizedBox(height: 16),
        _tableHead(ar),
        for (final (index, line) in invoice.lines.indexed)
          _unbroken([
            if (index > 0)
              pw.Divider(height: 0.5, thickness: 0.5, color: _hairline),
            _lineRow(ar, line),
          ]),
        _unbroken([
          _rule(),
          _total(ar, ar.total, invoice.total, color: _ink, bold: true),
          if (invoice.isDebt) ...[
            _total(ar, ar.invoicePaid, invoice.paid, color: _paid),
            _total(ar, ar.newSaleRemaining, invoice.remaining, color: _owed),
          ],
        ]),
      ],
    ),
  );
  return doc.save();
}

Future<pw.Font> _cairo(String weight) async =>
    pw.Font.ttf(await rootBundle.load(AssetsDir.fontsDir('Cairo-$weight'.ttf)));

pw.Widget _text(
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
      color: color ?? _ink,
    ),
  );
}

pw.Widget _unbroken(List<pw.Widget> children) => pw.Inseparable(
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: children,
  ),
);

pw.Widget _rule() => pw.Divider(height: 24, thickness: 0.75, color: _hairline);

pw.Widget _pair(pw.Widget start, pw.Widget? end) => pw.Row(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Expanded(child: start),
    if (end != null) pw.Expanded(child: end),
  ],
);

pw.Widget _field(String label, String value, {bool end = false}) => pw.Column(
  crossAxisAlignment: end
      ? pw.CrossAxisAlignment.end
      : pw.CrossAxisAlignment.start,
  children: [
    _text(label, size: 9, color: _muted),
    _text(value, size: 12),
  ],
);

pw.Widget _tableHead(AppLocalizations ar) => pw.Container(
  color: _band,
  padding: _cellPadding,
  child: _columns(_head(ar.saleLineProduct), [
    _head(ar.saleLineQuantity),
    _head(ar.invoicePrice),
    _head(ar.total),
  ]),
);

pw.Widget _head(String label) =>
    _text(label, size: 9, bold: true, color: _muted);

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

pw.Widget _lineRow(AppLocalizations ar, InvoiceLine line) => pw.Padding(
  padding: _cellPadding,
  child: _columns(
    pw.Row(
      children: [
        pw.Flexible(child: _text(invoiceLineName(line))),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4),
          child: _text('—'),
        ),
        _text(invoiceLineSize(ar, line)),
      ],
    ),
    [
      _text(invoiceLineQuantity(ar, line)),
      _text(invoiceAmount(line.unitPrice)),
      _text(invoiceAmount(line.total)),
    ],
  ),
);

pw.Widget _total(
  AppLocalizations ar,
  String label,
  Money amount, {
  required PdfColor color,
  bool bold = false,
}) {
  pw.Widget piece(String text) =>
      _text(text, size: bold ? 14 : 12, bold: bold, color: color);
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
