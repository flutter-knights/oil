import 'dart:ui';

import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/view/xlsx/xlsx_writer.dart';

import '../../../../support/export.dart';

const _columns = [
  XlsxColumn('التاريخ'),
  XlsxColumn('الصنف', width: 28),
  XlsxColumn('المصروفات', red: true),
  XlsxColumn('الصافي', bold: true),
  XlsxColumn('فاتورة'),
  XlsxColumn('لتر سايب'),
];

final _rows = [
  [
    DateTime(2026, 9, 25, 23, 59, 59),
    '\u2068Mobil Super 5W-30\u2069 — 4 لتر',
    const Money.pounds(1240),
    const Money(109050),
    1042,
    2.5,
  ],
  [
    DateTime(2026, 9, 24, 10),
    null,
    const Money.pounds(-200),
    const Money(-3050),
    1041,
    0.75,
  ],
];

final _total = [
  'الإجمالي',
  null,
  const Money.pounds(1040),
  const Money(106000),
  null,
  null,
];

xl.Sheet _summary() => decodeXlsx(
  buildXlsx([
    XlsxSheet('ملخص يومي', columns: _columns, rows: _rows, total: _total),
  ]),
)['ملخص يومي'];

xl.Data _cell(xl.Sheet sheet, String id) =>
    sheet.cell(xl.CellIndex.indexByString(id));

xl.CellStyle _style(xl.Sheet sheet, String id) => _cell(sheet, id).cellStyle!;

xl.ExcelColor _excel(Color color) => xl.ExcelColor.fromInt(color.toARGB32());

void main() {
  test(
    'every sheet is right to left, in the order given, and no Sheet1 is left',
    () {
      final book = decodeXlsx(
        buildXlsx(const [
          XlsxSheet('ملخص يومي', columns: _columns, rows: []),
          XlsxSheet('الأرباح بالفاتورة', columns: _columns, rows: []),
          XlsxSheet('المصروفات', columns: _columns, rows: []),
        ]),
      );

      expect(book.tables.keys, ['ملخص يومي', 'الأرباح بالفاتورة', 'المصروفات']);
      for (final sheet in book.tables.values) {
        expect(sheet.isRTL, isTrue, reason: sheet.sheetName);
      }
    },
  );

  test('the header row is bold green on green, with the column widths', () {
    final sheet = _summary();

    expect(
      [for (final cell in sheet.rows.first) cell?.value],
      [for (final column in _columns) xl.TextCellValue(column.header)],
    );
    for (final cell in sheet.rows.first) {
      final style = cell!.cellStyle!;
      expect(style.isBold, isTrue);
      expect(style.fontColor, _excel(AppColors.green700));
      expect(style.backgroundColor, _excel(AppColors.green050));
    }
    expect(sheet.getColumnWidths, {
      0: 12.0,
      1: 28.0,
      2: 12.0,
      3: 12.0,
      4: 12.0,
      5: 12.0,
    });
  });

  test('money is in pounds, whole as #,##0 and with piasters as #,##0.00', () {
    final sheet = _summary();

    expect(_cell(sheet, 'C2').value, const xl.IntCellValue(1240));
    expect(_style(sheet, 'C2').numberFormat, xl.NumFormat.standard_3);
    expect(_cell(sheet, 'D2').value, const xl.DoubleCellValue(1090.5));
    expect(_style(sheet, 'D2').numberFormat, xl.NumFormat.standard_4);
    expect(_cell(sheet, 'C3').value, const xl.IntCellValue(-200));
    expect(_style(sheet, 'C3').numberFormat, xl.NumFormat.standard_3);
    expect(_cell(sheet, 'D3').value, const xl.DoubleCellValue(-30.5));
    expect(_style(sheet, 'D3').numberFormat, xl.NumFormat.standard_4);
  });

  test('a date is a date cell shown as dd/mm/yyyy, without its time', () {
    final sheet = _summary();

    expect(
      _cell(sheet, 'A2').value,
      xl.DateCellValue(year: 2026, month: 9, day: 25),
    );
    expect(
      _style(sheet, 'A2').numberFormat,
      xl.NumFormat.custom(formatCode: 'dd/mm/yyyy'),
    );
  });

  test('counts and litres are plain numbers in General', () {
    final sheet = _summary();

    expect(_cell(sheet, 'E2').value, const xl.IntCellValue(1042));
    expect(_style(sheet, 'E2').numberFormat, xl.NumFormat.standard_0);
    expect(_cell(sheet, 'F2').value, const xl.DoubleCellValue(2.5));
    expect(_style(sheet, 'F2').numberFormat, xl.NumFormat.standard_0);
    expect(_cell(sheet, 'F3').value, const xl.DoubleCellValue(0.75));
  });

  test('text keeps its isolation marks', () {
    expect(
      _cell(_summary(), 'B2').value,
      xl.TextCellValue('\u2068Mobil Super 5W-30\u2069 — 4 لتر'),
    );
  });

  test('a null leaves its cell empty', () {
    final sheet = _summary();

    expect(_cell(sheet, 'B3').value, isNull);
    expect(_cell(sheet, 'B4').value, isNull);
  });

  test('a red column is red700 and a bold column bold, with no fill', () {
    final sheet = _summary();

    for (final id in ['C2', 'C3']) {
      expect(_style(sheet, id).fontColor, _excel(AppColors.red700));
      expect(_style(sheet, id).isBold, isFalse);
    }
    for (final id in ['D2', 'D3']) {
      expect(_style(sheet, id).fontColor, xl.ExcelColor.black);
      expect(_style(sheet, id).isBold, isTrue);
    }
    for (final id in ['A2', 'B2', 'E2', 'F2']) {
      expect(_style(sheet, id).fontColor, xl.ExcelColor.black);
      expect(_style(sheet, id).isBold, isFalse);
    }
    for (final id in ['A2', 'C2', 'D3']) {
      expect(_style(sheet, id).backgroundColor, xl.ExcelColor.none);
    }
  });

  test('the total row follows the rows, bold on grey050', () {
    final sheet = _summary();

    expect(sheet.maxRows, 4);
    expect(_cell(sheet, 'A4').value, xl.TextCellValue('الإجمالي'));
    expect(_cell(sheet, 'C4').value, const xl.IntCellValue(1040));
    expect(_cell(sheet, 'D4').value, const xl.IntCellValue(1060));
    for (final cell in sheet.rows[3]) {
      expect(cell!.cellStyle!.isBold, isTrue);
      expect(cell.cellStyle!.backgroundColor, _excel(AppColors.grey050));
    }
    expect(_style(sheet, 'C4').fontColor, _excel(AppColors.red700));
    expect(_style(sheet, 'A4').fontColor, xl.ExcelColor.black);
  });

  test('every cell is centred', () {
    for (final row in _summary().rows) {
      for (final cell in row) {
        expect(
          cell!.cellStyle!.horizontalAlignment,
          xl.HorizontalAlign.Center,
          reason: cell.cellIndex.cellId,
        );
      }
    }
  });

  test('a value of any other type is refused', () {
    expect(
      () => buildXlsx([
        const XlsxSheet(
          'ملخص يومي',
          columns: [XlsxColumn('الصافي')],
          rows: [
            [true],
          ],
        ),
      ]),
      throwsArgumentError,
    );
  });
}
