import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/view/xlsx/export_sheets.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/profit.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/debts.dart';
import '../../../../support/export.dart';
import '../../../../support/products.dart';
import '../../../../support/sales.dart';

final _ar = lookupAppLocalizations(const Locale('ar'));
final _today = DateTime(2026, 9, 25);
final _month = DateTime(2026, 9);

final _profits = ProfitsExport(
  month: _month,
  profit: Profit(
    sales: [
      sampleCostedSale(id: 1050, createdAt: DateTime(2026, 9, 30, 23, 59, 59)),
      sampleCostedSale(
        id: 1042,
        createdAt: DateTime(2026, 9, 25, 14, 14),
        total: const Money.pounds(780),
        cost: const Money.pounds(615),
      ),
      sampleCostedSale(
        id: 1041,
        createdAt: DateTime(2026, 9, 25, 10),
        isDebt: true,
        total: const Money.pounds(250),
        cost: const Money(28050),
      ),
    ],
    expenses: [
      Expense(
        id: 3,
        spentAt: DateTime(2026, 9, 28, 18),
        amount: const Money.pounds(150),
      ),
      Expense(
        id: 2,
        spentAt: DateTime(2026, 9, 25, 12),
        amount: const Money.pounds(40),
        title: 'كهربا',
      ),
    ],
  ),
);

Object? _plain(xl.Data? cell) => switch (cell?.value) {
  xl.TextCellValue(:final value) => value.text,
  xl.IntCellValue(:final value) => value,
  xl.DoubleCellValue(:final value) => value,
  final xl.DateCellValue date => date.asDateTimeLocal(),
  final other => other,
};

List<List<Object?>> _rows(ExportFile file, String sheet) => [
  for (final row in decodeXlsx(file.bytes)[sheet].rows)
    [for (final cell in row) _plain(cell)],
];

xl.NumFormat? _format(ExportFile file, String sheet, String id) => decodeXlsx(
  file.bytes,
)[sheet].cell(xl.CellIndex.indexByString(id)).cellStyle?.numberFormat;

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  test('each file is named for its button and its day or month', () {
    final files = [
      StockExport(day: _today, products: const []),
      ShortagesExport(day: _today, products: const []),
      CustomersExport(day: _today, customers: const []),
      SalesExport(month: _month, sales: const []),
      ProfitsExport(
        month: _month,
        profit: const Profit(sales: [], expenses: []),
      ),
    ];

    expect(
      [for (final data in files) exportFile(data, _ar).name],
      [
        'المخزون_25-09-2026.xlsx',
        'النواقص_25-09-2026.xlsx',
        'العملاء_25-09-2026.xlsx',
        'المبيعات_سبتمبر_2026.xlsx',
        'الأرباح_سبتمبر_2026.xlsx',
      ],
    );
  });

  test('the profit file holds 12\'s three sheets in order', () {
    final book = decodeXlsx(exportFile(_profits, _ar).bytes);

    expect(book.tables.keys, ['ملخص يومي', 'الأرباح بالفاتورة', 'المصروفات']);
  });

  test('the daily summary has a row per day, newest first, and the total', () {
    expect(_rows(exportFile(_profits, _ar), 'ملخص يومي'), [
      ['التاريخ', 'ربح المبيعات', 'المصروفات', 'الصافي'],
      [DateTime(2026, 9, 30), 100, 0, 100],
      [DateTime(2026, 9, 28), 0, 150, -150],
      [DateTime(2026, 9, 25), 134.5, 40, 94.5],
      ['الإجمالي', 234.5, 190, 44.5],
    ]);
    final file = exportFile(_profits, _ar);
    expect(_format(file, 'ملخص يومي', 'B5'), xl.NumFormat.standard_4);
    expect(_format(file, 'ملخص يومي', 'C5'), xl.NumFormat.standard_3);
    expect(_format(file, 'ملخص يومي', 'D5'), xl.NumFormat.standard_4);
  });

  test('the daily summary draws the expenses red and the net bold', () {
    final sheet = decodeXlsx(exportFile(_profits, _ar).bytes)['ملخص يومي'];
    xl.CellStyle style(String id) =>
        sheet.cell(xl.CellIndex.indexByString(id)).cellStyle!;

    expect(
      style('C2').fontColor,
      xl.ExcelColor.fromInt(AppColors.red700.toARGB32()),
    );
    expect(style('C2').isBold, isFalse);
    expect(style('D2').fontColor, xl.ExcelColor.black);
    expect(style('D2').isBold, isTrue);
    expect(style('B2').isBold, isFalse);
  });

  test('profit by invoice lists each sale\'s cost and price', () {
    expect(_rows(exportFile(_profits, _ar), 'الأرباح بالفاتورة'), [
      ['التاريخ', 'فاتورة', 'التكلفة', 'السعر'],
      [DateTime(2026, 9, 30), 1050, 300, 400],
      [DateTime(2026, 9, 25), 1042, 615, 780],
      [DateTime(2026, 9, 25), 1041, 280.5, 250],
    ]);
    final file = exportFile(_profits, _ar);
    expect(_format(file, 'الأرباح بالفاتورة', 'B2'), xl.NumFormat.standard_0);
    expect(_format(file, 'الأرباح بالفاتورة', 'C4'), xl.NumFormat.standard_4);
    expect(_format(file, 'الأرباح بالفاتورة', 'D4'), xl.NumFormat.standard_3);
  });

  test('the expenses sheet words an untitled expense «مصروف»', () {
    expect(_rows(exportFile(_profits, _ar), 'المصروفات'), [
      ['التاريخ', 'الوصف', 'المبلغ'],
      [DateTime(2026, 9, 28), 'مصروف', 150],
      [DateTime(2026, 9, 25), 'كهربا', 40],
    ]);
  });

  test('an empty month keeps its headers and totals zero', () {
    final file = exportFile(
      ProfitsExport(
        month: DateTime(2026, 10),
        profit: const Profit(sales: [], expenses: []),
      ),
      _ar,
    );

    expect(file.name, 'الأرباح_أكتوبر_2026.xlsx');
    expect(_rows(file, 'ملخص يومي'), [
      ['التاريخ', 'ربح المبيعات', 'المصروفات', 'الصافي'],
      ['الإجمالي', 0, 0, 0],
    ]);
    expect(_rows(file, 'الأرباح بالفاتورة'), [
      ['التاريخ', 'فاتورة', 'التكلفة', 'السعر'],
    ]);
    expect(_rows(file, 'المصروفات'), [
      ['التاريخ', 'الوصف', 'المبلغ'],
    ]);
  });

  test('the sales file shows كاش fully paid and آجل with its collections', () {
    final file = exportFile(
      SalesExport(
        month: _month,
        sales: [
          sampleCostedSale(
            id: 1043,
            createdAt: DateTime(2026, 9, 25, 14, 14),
            customerName: 'أحمد سعيد',
            isDebt: true,
            total: const Money.pounds(1000),
            paid: const Money.pounds(400),
          ),
          sampleCostedSale(id: 1042),
          sampleCostedSale(
            id: 1040,
            createdAt: DateTime(2026, 9, 24, 9, 5),
            customerName: 'محمود',
            isDebt: true,
            total: const Money(50050),
            paid: const Money(50050),
          ),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'المبيعات'), [
      [
        'التاريخ',
        'الوقت',
        'فاتورة',
        'العميل',
        'النوع',
        'الإجمالي',
        'المدفوع',
        'المتبقي',
      ],
      [
        DateTime(2026, 9, 25),
        '2:14 م',
        1043,
        'أحمد سعيد',
        'آجل',
        1000,
        400,
        600,
      ],
      [DateTime(2026, 9, 25), '10:00 ص', 1042, 'محمد', 'كاش', 400, 400, 0],
      [DateTime(2026, 9, 24), '9:05 ص', 1040, 'محمود', 'آجل', 500.5, 500.5, 0],
    ]);
    expect(_format(file, 'المبيعات', 'F2'), xl.NumFormat.standard_3);
    expect(_format(file, 'المبيعات', 'F4'), xl.NumFormat.standard_4);
  });

  test('the stock file leaves an absent price empty', () {
    final file = exportFile(
      StockExport(
        day: _today,
        products: [
          sampleProduct(name: 'Mobil Super 5W-30'),
          sampleProduct(
            id: 2,
            brand: 'Castrol',
            grade: 'GTX 20W-50',
            sizeMl: 1000,
            saleMode: SaleMode.whole,
            sealedQty: 18,
            looseMl: 0,
            minSealed: 0,
          ),
          sampleProduct(
            id: 3,
            brand: 'Shell',
            grade: 'Helix HX7',
            sizeMl: 20000,
            saleMode: SaleMode.liter,
            sealedQty: 1,
            looseMl: 7500,
          ),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'المخزون'), [
      [
        'الصنف',
        'المقفول',
        'لتر سايب',
        'حد النقص',
        'سعر الجركن/العبوة',
        'سعر اللتر',
      ],
      ['\u2068Mobil Super 5W-30\u2069 — 4 لتر', 12, 2.5, 3, 950, 260],
      ['\u2068Castrol GTX 20W-50\u2069 — 1 لتر', 18, 0, 0, 950, null],
      ['\u2068Shell Helix HX7\u2069 — 20 لتر', 1, 7.5, 3, null, 260],
    ]);
    expect(_format(file, 'المخزون', 'C2'), xl.NumFormat.standard_0);
    expect(_format(file, 'المخزون', 'E2'), xl.NumFormat.standard_3);
    expect(_format(file, 'المخزون', 'F2'), xl.NumFormat.standard_3);
    expect(decodeXlsx(file.bytes)['المخزون'].getColumnWidths, {
      0: 28.0,
      1: 12.0,
      2: 12.0,
      3: 12.0,
      4: 12.0,
      5: 12.0,
    });
  });

  test('the shortages file adds the stock line', () {
    final file = exportFile(
      ShortagesExport(
        day: _today,
        products: [
          sampleProduct(sealedQty: -2, looseMl: 0),
          sampleProduct(id: 2, sealedQty: 2),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'النواقص'), [
      [
        'الصنف',
        'المقفول',
        'لتر سايب',
        'حد النقص',
        'سعر الجركن/العبوة',
        'سعر اللتر',
        'المخزون',
      ],
      [
        '\u2068Mobil 5W-30\u2069 — 4 لتر',
        -2,
        0,
        3,
        950,
        260,
        'سالب جركنين · 0 لتر سايب · راجع العدّ',
      ],
      [
        '\u2068Mobil 5W-30\u2069 — 4 لتر',
        2,
        2.5,
        3,
        950,
        260,
        'جركنين · 2.5 لتر سايب',
      ],
    ]);
    expect(decodeXlsx(file.bytes)['النواقص'].getColumnWidth(6), 34.0);
  });

  test('the customers file leaves an absent phone empty', () {
    final file = exportFile(
      CustomersExport(
        day: _today,
        customers: [
          sampleStatement(),
          sampleStatement(
            customer: sampleCustomer(id: 3, name: 'محمد'),
            open: const [],
            payments: const [],
          ),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'العملاء'), [
      ['اسم العميل', 'التليفون', 'المتبقي عليه', 'الفواتير المفتوحة'],
      ['أحمد سعيد', '01012345678', 1300, 2],
      ['محمد', null, 0, 0],
    ]);
    expect(_format(file, 'العملاء', 'C2'), xl.NumFormat.standard_3);
  });
}
