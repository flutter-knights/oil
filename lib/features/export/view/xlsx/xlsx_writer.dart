import 'dart:typed_data';
import 'dart:ui';

import 'package:excel_plus/excel_plus.dart' as xl;

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/money.dart';

class XlsxColumn {
  final String header;
  final double width;
  final bool red;
  final bool bold;

  const XlsxColumn(
    this.header, {
    this.width = 12,
    this.red = false,
    this.bold = false,
  });
}

class XlsxSheet {
  final String name;
  final List<XlsxColumn> columns;
  final List<List<Object?>> rows;
  final List<Object?>? total;

  const XlsxSheet(
    this.name, {
    required this.columns,
    required this.rows,
    this.total,
  });
}

final _dateFormat = xl.NumFormat.custom(formatCode: 'dd/mm/yyyy');

final _heading = _style(
  bold: true,
  color: AppColors.green700,
  fill: AppColors.green050,
);

Uint8List buildXlsx(List<XlsxSheet> sheets) {
  final book = xl.Excel.createExcel();
  book.rename(book.getDefaultSheet()!, sheets.first.name);
  for (final spec in sheets) {
    final sheet = book[spec.name]..isRTL = true;
    final columns = spec.columns;
    for (final (index, column) in columns.indexed) {
      sheet.setColumnWidth(index, column.width);
    }
    final headers = [for (final column in columns) column.header];
    _writeRow(sheet, 0, headers, List.filled(columns.length, _heading));
    final body = [
      for (final column in columns)
        _style(bold: column.bold, color: _ink(column)),
    ];
    for (final (index, row) in spec.rows.indexed) {
      _writeRow(sheet, index + 1, row, body);
    }
    final total = spec.total;
    if (total != null) {
      _writeRow(sheet, spec.rows.length + 1, total, [
        for (final column in columns)
          _style(bold: true, color: _ink(column), fill: AppColors.grey050),
      ]);
    }
  }
  return Uint8List.fromList(book.encode()!);
}

void _writeRow(
  xl.Sheet sheet,
  int row,
  List<Object?> cells,
  List<xl.CellStyle> styles,
) {
  for (final (column, cell) in cells.indexed) {
    final (value, format) = _cell(cell);
    sheet.updateCell(
      xl.CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      value,
      cellStyle: styles[column].copyWith(numberFormat: format),
    );
  }
}

(xl.CellValue?, xl.NumFormat) _cell(Object? value) => switch (value) {
  null => (null, xl.NumFormat.standard_0),
  String text => (xl.TextCellValue(text), xl.NumFormat.standard_0),
  Money(:final piasters) when piasters % 100 == 0 => (
    xl.IntCellValue(piasters ~/ 100),
    xl.NumFormat.standard_3,
  ),
  Money(:final piasters) => (
    xl.DoubleCellValue(piasters / 100),
    xl.NumFormat.standard_4,
  ),
  int count => (xl.IntCellValue(count), xl.NumFormat.standard_0),
  double litres => (xl.DoubleCellValue(litres), xl.NumFormat.standard_0),
  DateTime date => (xl.DateCellValue.fromDateTime(date), _dateFormat),
  _ => throw ArgumentError.value(value, 'value', 'not a cell'),
};

Color? _ink(XlsxColumn column) => column.red ? AppColors.red700 : null;

xl.CellStyle _style({required bool bold, Color? color, Color? fill}) =>
    xl.CellStyle(
      bold: bold,
      fontColorHex: color == null ? xl.ExcelColor.black : _excel(color),
      backgroundColorHex: fill == null ? xl.ExcelColor.none : _excel(fill),
      horizontalAlign: xl.HorizontalAlign.Center,
    );

xl.ExcelColor _excel(Color color) => xl.ExcelColor.fromInt(color.toARGB32());
