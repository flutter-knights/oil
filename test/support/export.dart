import 'dart:io';

import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view/xlsx/export_sheets.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

class FakeExportCubit extends Cubit<ExportState> implements ExportCubit {
  FakeExportCubit() : super(const ExportState());

  final exported = <ExportKind>[];
  var doneCalls = 0;

  @override
  SalesRepository get salesRepository => throw UnimplementedError();

  @override
  ProductsRepository get productsRepository => throw UnimplementedError();

  @override
  DebtsRepository get debtsRepository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  Future<void> export(ExportKind kind) async => exported.add(kind);

  @override
  void done() {
    doneCalls++;
    emit(const ExportState());
  }

  void push(ExportState state) => emit(state);
}

xl.Excel decodeXlsx(Uint8List bytes) => xl.Excel.decodeBytes(bytes);

Object? _plain(xl.Data? cell) => switch (cell?.value) {
  xl.TextCellValue(:final value) => value.text,
  xl.IntCellValue(:final value) => value,
  xl.DoubleCellValue(:final value) => value,
  final xl.DateCellValue date => date.asDateTimeLocal(),
  final other => other,
};

List<List<Object?>> sheetRows(ExportFile file, String sheet) => [
  for (final row in decodeXlsx(file.bytes)[sheet].rows)
    [for (final cell in row) _plain(cell)],
];

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _share = MethodChannel('dev.fluttercommunity.plus/share');

List<MethodCall> mockShare({PlatformException? error}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final temp = Directory.systemTemp.createTempSync();
  final calls = <MethodCall>[];
  messenger
    ..setMockMethodCallHandler(
      _pathProvider,
      (call) async => call.method == 'getTemporaryDirectory' ? temp.path : null,
    )
    ..setMockMethodCallHandler(_share, (call) async {
      calls.add(call);
      if (error != null) throw error;
      return null;
    });
  addTearDown(() {
    messenger
      ..setMockMethodCallHandler(_pathProvider, null)
      ..setMockMethodCallHandler(_share, null);
    temp.deleteSync(recursive: true);
  });
  return calls;
}

Future<void> settleShare(WidgetTester tester, List<MethodCall> calls) async {
  for (var round = 0; round < 100 && calls.isEmpty; round++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pump();
}
