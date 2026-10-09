import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/model/export_sale.dart';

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
