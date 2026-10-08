import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/invoice.dart';
import '../../model/line_unit.dart';
import 'pdf_text.dart';

String invoiceLineName(InvoiceLine line) =>
    pdfText(line.name ?? '${line.brand} ${line.grade}');

String invoiceLineSize(AppLocalizations ar, InvoiceLine line) => pdfText(
  switch (line.unit) {
    LineUnit.whole => ar.shortageLitres(AppFormat.decimal(line.sizeMl / 1000)),
    LineUnit.liter => ar.invoiceLoose,
  },
);

String invoiceLineQuantity(AppLocalizations ar, InvoiceLine line) =>
    pdfText(switch (line.unit) {
      LineUnit.whole =>
        line.sizeMl <= 1000
            ? ar.saleLineBottles(line.count)
            : ar.saleLineJerrycans(line.count),
      LineUnit.liter => ar.shortageLitres('${line.count}'),
    });

String invoiceAmount(Money amount) => pdfText(AppFormat.money(amount));
