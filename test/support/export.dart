import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/model/export_sale.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/data/products_repository.dart';

ExportSale sampleExportSale({
  int id = 1,
  DateTime? createdAt,
  String customerName = 'محمد',
  bool isDebt = false,
  Money total = const Money.pounds(400),
  Money paid = Money.zero,
  Money cost = const Money.pounds(300),
}) => ExportSale(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 25, 10),
  customerName: customerName,
  isDebt: isDebt,
  total: total,
  paid: paid,
  cost: cost,
);

class MockExportRepository extends Mock implements ExportRepository {}

class FakeExportCubit extends Cubit<ExportState> implements ExportCubit {
  FakeExportCubit() : super(const ExportState());

  final exported = <ExportKind>[];
  var doneCalls = 0;

  @override
  ExportRepository get repository => throw UnimplementedError();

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
