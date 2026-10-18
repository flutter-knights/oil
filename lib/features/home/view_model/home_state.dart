import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../../debts/model/statement.dart';
import '../../products/model/product.dart';

sealed class HomeState extends Equatable {
  final DateTime today;

  const HomeState({required this.today});

  @override
  List<Object?> get props => [today];
}

final class HomeLoading extends HomeState {
  const HomeLoading({required super.today});
}

final class HomeLoaded extends HomeState {
  final Money debt;
  final int debtors;
  final int customers;
  final Money profit;
  final List<Product> lowStock;
  final List<Statement> topDebtors;
  final int todaySalesCount;
  final Money todayCash;
  final Money todayDebt;
  final Money monthNet;
  final Money lastMonthNet;

  const HomeLoaded({
    required super.today,
    required this.debt,
    required this.debtors,
    required this.customers,
    required this.profit,
    required this.lowStock,
    required this.topDebtors,
    required this.todaySalesCount,
    required this.todayCash,
    required this.todayDebt,
    required this.monthNet,
    required this.lastMonthNet,
  });

  @override
  List<Object?> get props => [
    ...super.props,
    debt,
    debtors,
    customers,
    profit,
    lowStock,
    topDebtors,
    todaySalesCount,
    todayCash,
    todayDebt,
    monthNet,
    lastMonthNet,
  ];
}

final class HomeError extends HomeState {
  final Failure failure;

  const HomeError({required super.today, required this.failure});

  @override
  List<Object?> get props => [...super.props, failure];
}
