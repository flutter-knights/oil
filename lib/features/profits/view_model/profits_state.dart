import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../sales/model/profit.dart';
import '../model/profit_period.dart';

sealed class ProfitsState extends Equatable {
  final ProfitPeriod period;
  final DateTime start;
  final DateTime today;

  const ProfitsState({
    required this.period,
    required this.start,
    required this.today,
  });

  bool get isCurrent => start == period.startOf(today);

  @override
  List<Object?> get props => [period, start, today];
}

final class ProfitsLoading extends ProfitsState {
  const ProfitsLoading({
    required super.period,
    required super.start,
    required super.today,
  });
}

final class ProfitsLoaded extends ProfitsState {
  final Profit profit;

  const ProfitsLoaded({
    required super.period,
    required super.start,
    required super.today,
    required this.profit,
  });

  @override
  List<Object?> get props => [...super.props, profit];
}

final class ProfitsError extends ProfitsState {
  final Failure failure;

  const ProfitsError({
    required super.period,
    required super.start,
    required super.today,
    required this.failure,
  });

  @override
  List<Object?> get props => [...super.props, failure];
}
