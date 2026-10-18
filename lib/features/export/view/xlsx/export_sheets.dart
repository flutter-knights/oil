import 'dart:typed_data';

import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../debts/model/statement.dart';
import '../../../products/model/product.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../../sales/model/costed_sale.dart';
import '../../model/export_data.dart';
import '../widgets/export_text.dart';
import 'xlsx_writer.dart';

typedef ExportFile = ({String name, Uint8List bytes});

const _nameWidth = 28.0;
const _stockLineWidth = 34.0;

ExportFile exportFile(ExportData data, AppLocalizations ar) {
  final stem = data.kind.label(ar);
  final (period, sheets) = switch (data) {
    StockExport(:final day, :final products) => (
      AppFormat.fileDate(day),
      [_products(stem, products, ar)],
    ),
    ShortagesExport(:final day, :final products) => (
      AppFormat.fileDate(day),
      [_products(stem, products, ar, withStock: true)],
    ),
    CustomersExport(:final day, :final customers) => (
      AppFormat.fileDate(day),
      [_customers(stem, customers, ar)],
    ),
    SalesExport(:final month, :final sales) => (
      AppFormat.fileMonth(month),
      [_sales(stem, sales, ar)],
    ),
    ProfitsExport profits => (
      AppFormat.fileMonth(profits.month),
      _profits(profits, ar),
    ),
  };
  return (name: '${stem}_$period.xlsx', bytes: buildXlsx(sheets));
}

XlsxSheet _products(
  String name,
  List<Product> products,
  AppLocalizations ar, {
  bool withStock = false,
}) => XlsxSheet(
  name,
  columns: [
    XlsxColumn(ar.saleLineProduct, width: _nameWidth),
    XlsxColumn(ar.exportSealed),
    XlsxColumn(ar.looseLitres),
    XlsxColumn(ar.minSealed),
    XlsxColumn(ar.exportUnitPrice),
    XlsxColumn(ar.literPrice),
    if (withStock) XlsxColumn(ar.exportStock, width: _stockLineWidth),
  ],
  rows: [
    for (final product in products)
      [
        product.sizedTitle(ar),
        product.sealedQty,
        product.looseMl / 1000,
        product.minSealed,
        product.wholePrice,
        product.literPrice,
        if (withStock) product.stockLine(ar),
      ],
  ],
);

XlsxSheet _customers(
  String name,
  List<Statement> customers,
  AppLocalizations ar,
) => XlsxSheet(
  name,
  columns: [
    XlsxColumn(ar.newSaleCustomer, width: _nameWidth),
    XlsxColumn(ar.shopPhone),
    XlsxColumn(ar.statementOwes),
    XlsxColumn(ar.openInvoicesHeader),
  ],
  rows: [
    for (final statement in customers)
      [
        statement.customer.name,
        statement.customer.phone,
        statement.remaining,
        statement.open.length,
      ],
  ],
);

XlsxSheet _sales(String name, List<CostedSale> sales, AppLocalizations ar) =>
    XlsxSheet(
      name,
      columns: [
        XlsxColumn(ar.invoiceDate),
        XlsxColumn(ar.exportTime),
        XlsxColumn(ar.exportInvoice),
        XlsxColumn(ar.invoiceCustomer, width: _nameWidth),
        XlsxColumn(ar.exportSaleType),
        XlsxColumn(ar.total),
        XlsxColumn(ar.invoicePaid),
        XlsxColumn(ar.invoiceRemaining),
      ],
      rows: [
        for (final sale in sales)
          [
            sale.createdAt,
            AppFormat.time(sale.createdAt, ar.localeName),
            sale.id,
            sale.customerName,
            sale.isDebt ? ar.saleBadgeDebt : ar.saleBadgeCash,
            sale.total,
            sale.collected,
            sale.remaining,
          ],
      ],
    );

List<XlsxSheet> _profits(ProfitsExport profits, AppLocalizations ar) {
  final profit = profits.profit;
  return [
    XlsxSheet(
      ar.exportDaily,
      columns: [
        XlsxColumn(ar.invoiceDate),
        XlsxColumn(ar.exportSalesProfit),
        XlsxColumn(ar.exportExpenses, red: true),
        XlsxColumn(ar.exportNet, bold: true),
      ],
      rows: [
        for (final day in profit.days)
          [day.day, day.salesProfit, day.expenses, day.net],
      ],
      total: [ar.total, profit.salesProfit, profit.expenseTotal, profit.net],
    ),
    XlsxSheet(
      ar.exportProfitByInvoice,
      columns: [
        XlsxColumn(ar.invoiceDate),
        XlsxColumn(ar.exportInvoice),
        XlsxColumn(ar.cost),
        XlsxColumn(ar.invoicePrice),
      ],
      rows: [
        for (final sale in profit.sales)
          [sale.createdAt, sale.id, sale.cost, sale.total],
      ],
    ),
    XlsxSheet(
      ar.exportExpenses,
      columns: [
        XlsxColumn(ar.invoiceDate),
        XlsxColumn(ar.expenseTitle, width: _nameWidth),
        XlsxColumn(ar.amount),
      ],
      rows: [
        for (final expense in profit.expenses)
          [
            expense.spentAt,
            expense.title ?? ar.expenseUntitled,
            expense.amount,
          ],
      ],
    ),
  ];
}
