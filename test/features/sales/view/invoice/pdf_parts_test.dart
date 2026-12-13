import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/view/invoice/pdf_parts.dart';
import 'package:oil/l10n/gen/app_localizations.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../support/sales.dart';

Iterable<String> _texts(pw.Widget widget) sync* {
  if (widget is pw.RichText) yield (widget.text as pw.TextSpan).text ?? '';
  if (widget is pw.SingleChildWidget && widget.child != null) {
    yield* _texts(widget.child!);
  }
  if (widget is pw.MultiChildWidget) {
    for (final child in widget.children) {
      yield* _texts(child);
    }
  }
}

PrintedLine _printed(InvoiceLine line) =>
    PrintedLine(line: line, total: line.total);

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  test('a container row joins its name and size with a dash', () {
    expect(
      _texts(pdfLineRow(ar, _printed(sampleInvoiceLine()))),
      contains('—'),
    );
  });

  test('a piece row draws its name with no dash and no size', () {
    final texts = _texts(
      pdfLineRow(
        ar,
        _printed(
          sampleInvoiceLine(name: 'فلتر زيت', brand: '', grade: '', sizeMl: 0),
        ),
      ),
    ).toList();

    expect(texts, isNot(contains('—')));
    expect(texts, isNot(contains('')));
  });
}
