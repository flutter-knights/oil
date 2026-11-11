import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/invoice.dart';
import '../../model/line_unit.dart';
import 'pdf_text.dart';

String invoiceLineName(InvoiceLine line) =>
    pdfText(line.name ?? '${line.brand} ${line.grade}');

String invoiceLineSize(AppLocalizations ar, InvoiceLine line) => pdfText(
  switch (line.unit) {
    LineUnit.whole when unitNoun(line.sizeMl) == UnitNoun.piece => '',
    LineUnit.whole => ar.shortageLitres(AppFormat.decimal(line.sizeMl / 1000)),
    LineUnit.liter => ar.invoiceLoose,
  },
);

String invoiceLineQuantity(AppLocalizations ar, InvoiceLine line) =>
    pdfText(switch (line.unit) {
      LineUnit.whole => switch (unitNoun(line.sizeMl)) {
        UnitNoun.bottle => ar.saleLineBottles(line.count),
        UnitNoun.jerrycan => ar.saleLineJerrycans(line.count),
        UnitNoun.piece => ar.saleLinePieces(line.count),
      },
      LineUnit.liter => ar.shortageLitres(AppFormat.decimal(line.qty / 1000)),
    });

String invoiceAmount(Money amount) => pdfText(AppFormat.money(amount));
