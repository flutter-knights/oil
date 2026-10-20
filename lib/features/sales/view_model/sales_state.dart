import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../model/expense.dart';
import '../model/sale_summary.dart';

sealed class SalesState extends Equatable {
  final DateTime day;
  final DateTime today;

  const SalesState({required this.day, required this.today});

  @override
  List<Object?> get props => [day, today];
}

final class SalesLoading extends SalesState {
  const SalesLoading({required super.day, required super.today});
}

final class SalesLoaded extends SalesState {
  final List<SaleSummary> sales;
  final List<SaleSummary> matches;
  final List<Expense> expenses;
  final String query;

  const SalesLoaded({
    required super.day,
    required super.today,
    required this.sales,
    required this.matches,
    required this.expenses,
    this.query = '',
  });

  Money get total => sales
      .where((sale) => !sale.isVoided)
      .fold(Money.zero, (sum, sale) => sum + sale.total);

  Money get expensesTotal =>
      expenses.fold(Money.zero, (sum, expense) => sum + expense.amount);

  int get debtCount =>
      sales.where((sale) => sale.isDebt && !sale.isVoided).length;

  @override
  List<Object?> get props => [...super.props, sales, matches, expenses, query];
}

final class SalesError extends SalesState {
  final Failure failure;

  const SalesError({
    required super.day,
    required super.today,
    required this.failure,
  });

  @override
  List<Object?> get props => [...super.props, failure];
}
