import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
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

  const HomeLoaded({
    required super.today,
    required this.debt,
    required this.debtors,
    required this.customers,
    required this.profit,
    required this.lowStock,
  });

  @override
  List<Object?> get props => [
    ...super.props,
    debt,
    debtors,
    customers,
    profit,
    lowStock,
  ];
}

final class HomeError extends HomeState {
  final Failure failure;

  const HomeError({required super.today, required this.failure});

  @override
  List<Object?> get props => [...super.props, failure];
}
