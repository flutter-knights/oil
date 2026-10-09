import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../debts/model/statement.dart';
import '../../products/model/product.dart';
import '../../sales/model/expense.dart';
import 'day_profit.dart';
import 'export_kind.dart';
import 'export_sale.dart';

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
  final List<ExportSale> sales;

  const SalesExport({required this.month, required this.sales});

  @override
  ExportKind get kind => ExportKind.sales;

  @override
  List<Object?> get props => [month, sales];
}

final class ProfitsExport extends ExportData {
  final DateTime month;
  final List<ExportSale> sales;
  final List<Expense> expenses;

  const ProfitsExport({
    required this.month,
    required this.sales,
    required this.expenses,
  });

  @override
  ExportKind get kind => ExportKind.profits;

  List<DayProfit> get days {
    final profit = <DateTime, Money>{};
    final spent = <DateTime, Money>{};
    for (final sale in sales) {
      final day = _day(sale.createdAt);
      profit[day] = (profit[day] ?? Money.zero) + sale.profit;
    }
    for (final expense in expenses) {
      final day = _day(expense.spentAt);
      spent[day] = (spent[day] ?? Money.zero) + expense.amount;
    }
    final newestFirst = {...profit.keys, ...spent.keys}.toList()
      ..sort((a, b) => b.compareTo(a));
    return [
      for (final day in newestFirst)
        DayProfit(
          day: day,
          salesProfit: profit[day] ?? Money.zero,
          expenses: spent[day] ?? Money.zero,
        ),
    ];
  }

  Money get salesProfit =>
      sales.fold(Money.zero, (sum, sale) => sum + sale.profit);

  Money get expenseTotal =>
      expenses.fold(Money.zero, (sum, expense) => sum + expense.amount);

  Money get net => salesProfit - expenseTotal;

  @override
  List<Object?> get props => [month, sales, expenses];

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
