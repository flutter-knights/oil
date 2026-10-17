import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'costed_sale.dart';
import 'day_profit.dart';
import 'expense.dart';

class Profit extends Equatable {
  final List<CostedSale> sales;
  final List<Expense> expenses;

  const Profit({required this.sales, required this.expenses});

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

  Money get salesTotal =>
      sales.fold(Money.zero, (sum, sale) => sum + sale.total);

  Money get cost => sales.fold(Money.zero, (sum, sale) => sum + sale.cost);

  Money get salesProfit =>
      sales.fold(Money.zero, (sum, sale) => sum + sale.profit);

  Money get expenseTotal =>
      expenses.fold(Money.zero, (sum, expense) => sum + expense.amount);

  Money get net => salesProfit - expenseTotal;

  @override
  List<Object?> get props => [sales, expenses];

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
