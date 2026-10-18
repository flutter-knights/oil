import 'package:equatable/equatable.dart';

import '../../debts/model/statement.dart';
import '../../products/model/product.dart';
import '../../sales/model/costed_sale.dart';
import '../../sales/model/profit.dart';
import 'export_kind.dart';

sealed class ExportData extends Equatable {
  const ExportData();

  ExportKind get kind;
}

final class StockExport extends ExportData {
  final DateTime day;
  final List<Product> products;

  const StockExport({required this.day, required this.products});

  @override
  ExportKind get kind => ExportKind.stock;

  @override
  List<Object?> get props => [day, products];
}

final class ShortagesExport extends ExportData {
  final DateTime day;
  final List<Product> products;

  const ShortagesExport({required this.day, required this.products});

  @override
  ExportKind get kind => ExportKind.shortages;

  @override
  List<Object?> get props => [day, products];
}

final class CustomersExport extends ExportData {
  final DateTime day;
  final List<Statement> customers;

  const CustomersExport({required this.day, required this.customers});

  @override
  ExportKind get kind => ExportKind.customers;

  @override
  List<Object?> get props => [day, customers];
}

final class SalesExport extends ExportData {
  final DateTime month;
  final List<CostedSale> sales;

  const SalesExport({required this.month, required this.sales});

  @override
  ExportKind get kind => ExportKind.sales;

  @override
  List<Object?> get props => [month, sales];
}

final class ProfitsExport extends ExportData {
  final DateTime month;
  final Profit profit;

  const ProfitsExport({required this.month, required this.profit});

  @override
  ExportKind get kind => ExportKind.profits;

  @override
  List<Object?> get props => [month, profit];
}
